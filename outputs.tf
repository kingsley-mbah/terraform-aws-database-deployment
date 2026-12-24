output "writer_endpoint" {
  description = "DNS endpoint for read/write connections."
  value       = module.aurora.writer_endpoint
}

output "reader_endpoint" {
  description = "DNS endpoint for read traffic; without readers, it can route to the writer."
  value       = module.aurora.reader_endpoint
}

output "master_secret_arn" {
  description = "ARN of the RDS-managed Secrets Manager secret, not the password."
  value       = module.aurora.master_secret_arn
}

output "database_security_group_id" {
  value = module.aurora.database_security_group_id
}
