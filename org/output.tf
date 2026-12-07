output "log_archive_id" {
  description = "Log-archive account ID"
  value       = aws_organizations_account.log_archive.id
}

output "workload_dev_id" {
  description = "Workload-dev account ID"
  value       = aws_organizations_account.workload_dev.id
}

output "workload_dev_account_id" {
  description = "Account ID while assuming OrganizationAccountAccessRole in workload-dev"
  value       = data.aws_caller_identity.workload_dev.account_id
}

output "workload_dev_caller_arn" {
  description = "ARN of assumed-role session Terraform uses in workload-dev"
  value       = data.aws_caller_identity.workload_dev.arn
}
