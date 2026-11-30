variable "region" {
  description = "AWS Region"
  type        = string
  default     = "us-east-1"
}

variable "admin_email" {
  description = "Primary email for the SSO Admin User"
  type        = string
  sensitive   = true
}