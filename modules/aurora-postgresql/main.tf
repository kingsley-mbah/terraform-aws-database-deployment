data "aws_subnet" "database" {
  for_each = var.deployment.subnet_ids
  id       = each.value
}

data "aws_security_group" "application" {
  id = var.deployment.application_sg_id
}

resource "aws_db_subnet_group" "database" {
  name       = var.deployment.name
  subnet_ids = var.deployment.subnet_ids

  lifecycle {
    precondition {
      condition     = alltrue([for subnet in data.aws_subnet.database : subnet.vpc_id == var.deployment.vpc_id])
      error_message = "All database subnets must belong to the specified VPC."
    }

    precondition {
      condition     = length(toset([for subnet in data.aws_subnet.database : subnet.availability_zone])) >= 2
      error_message = "Database subnets must span at least two Availability Zones."
    }

    precondition {
      condition     = data.aws_security_group.application.vpc_id == var.deployment.vpc_id
      error_message = "The application security group must belong to the specified VPC."
    }
  }
}

resource "aws_security_group" "database" {
  name        = var.deployment.name
  description = "Aurora PostgreSQL access from approved application security group"
  vpc_id      = var.deployment.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "postgresql" {
  security_group_id            = aws_security_group.database.id
  referenced_security_group_id = var.deployment.application_sg_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "PostgreSQL from application clients"
}

resource "aws_cloudwatch_log_group" "postgresql" {
  name              = "/aws/rds/cluster/${var.deployment.name}/postgresql"
  retention_in_days = 30
}

resource "aws_rds_cluster" "database" {
  cluster_identifier          = var.deployment.name
  engine                      = "aurora-postgresql"
  engine_version              = var.deployment.engine_version
  database_name               = "appdb"
  master_username             = "dbadmin"
  manage_master_user_password = true
  port                        = 5432
  storage_encrypted           = true
  db_subnet_group_name        = aws_db_subnet_group.database.name
  vpc_security_group_ids      = [aws_security_group.database.id]

  backup_retention_period         = var.deployment.backup_retention_days
  preferred_backup_window         = "03:00-04:00"
  preferred_maintenance_window    = "sun:05:00-sun:06:00"
  copy_tags_to_snapshot           = true
  deletion_protection             = var.deployment.deletion_protection
  skip_final_snapshot             = false
  final_snapshot_identifier       = var.deployment.final_snapshot_id
  enabled_cloudwatch_logs_exports = ["postgresql"]
  apply_immediately               = false

  depends_on = [aws_cloudwatch_log_group.postgresql]
}

# Aurora manages writer election. Promotion tiers guide failover preference;
# a resource name or index is not a permanent writer/reader assignment.
resource "aws_rds_cluster_instance" "database" {
  count = 1 + var.deployment.reader_count

  identifier                 = "${var.deployment.name}-${count.index + 1}"
  cluster_identifier         = aws_rds_cluster.database.id
  instance_class             = var.deployment.instance_class
  engine                     = aws_rds_cluster.database.engine
  engine_version             = aws_rds_cluster.database.engine_version
  db_subnet_group_name       = aws_db_subnet_group.database.name
  publicly_accessible        = false
  promotion_tier             = count.index
  auto_minor_version_upgrade = true
  apply_immediately          = false
}

resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  count = length(aws_rds_cluster_instance.database)

  alarm_name          = "${aws_rds_cluster_instance.database[count.index].identifier}-high-cpu"
  alarm_description   = "Investigate sustained CPU utilization above 80 percent."
  namespace           = "AWS/RDS"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 3
  datapoints_to_alarm = 3
  threshold           = 80
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "missing"

  dimensions = {
    DBInstanceIdentifier = aws_rds_cluster_instance.database[count.index].identifier
  }
}
