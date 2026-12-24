output "writer_endpoint" {
  value = aws_rds_cluster.database.endpoint
}

output "reader_endpoint" {
  value = aws_rds_cluster.database.reader_endpoint
}

output "master_secret_arn" {
  value = aws_rds_cluster.database.master_user_secret[0].secret_arn
}

output "database_security_group_id" {
  value = aws_security_group.database.id
}
