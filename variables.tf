variable "aws_region" {
  description = "AWS region where the existing network and Aurora cluster reside."
  type        = string
  default     = "us-east-1"
}

variable "deployment" {
  description = "Aurora deployment settings. Supply existing private network resources."
  type        = object({
    name                  = string
    vpc_id                = string
    subnet_ids            = set(string)
    application_sg_id     = string
    engine_version        = string
    instance_class        = optional(string, "db.r6g.large")
    reader_count          = optional(number, 0)
    backup_retention_days = optional(number, 7)
    deletion_protection   = optional(bool, true)
    final_snapshot_id     = string
    environment           = optional(string, "lab")
  })

  validation {
    condition     = length(var.deployment.subnet_ids) >= 2
    error_message = "Provide at least two private subnets in different Availability Zones."
  }

  validation {
    condition     = contains([0, 1, 2], var.deployment.reader_count)
    error_message = "reader_count must be 0, 1, or 2."
  }

  validation {
    condition     = var.deployment.backup_retention_days >= 1 && var.deployment.backup_retention_days <= 35 && floor(var.deployment.backup_retention_days) == var.deployment.backup_retention_days
    error_message = "Backup retention must be a whole number between 1 and 35 days."
  }
}
