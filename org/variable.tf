variable "region" {
  description = "AWS Region"
  type        = string
  default     = "us-east-1"
}

variable "log_archive_email" {
  description = "Log Archive Account Email Address"
  type        = string
  sensitive   = true
}

variable "workload_dev_email" {
  description = "Workload-Dev Account Email Address"
  type        = string
  sensitive   = true
}