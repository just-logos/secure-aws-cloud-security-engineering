output "state_bucket_name" {
  description = "Name of the S3 bucket that stores Terraform state"
  value       = aws_s3_bucket.state.id
}

output "state_bucket_arn" {
  description = "ARN of the S3 bucket that stores Terraform state"
  value       = aws_s3_bucket.state.arn
}

output "state_bucket_region" {
  description = "Region of the S3 bucket that stores Terraform state"
  value       = var.region
}