resource "aws_organizations_organization" "org" {
  feature_set = "ALL"

  aws_service_access_principals = [
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "securityhub.amazonaws.com",
    "sso.amazonaws.com"
  ]

  enabled_policy_types = [
    "SERVICE_CONTROL_POLICY"
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_organizations_organizational_unit" "security" {
  name      = "Security"
  parent_id = aws_organizations_organization.org.roots[0].id
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.org.roots[0].id
}

resource "aws_organizations_account" "log_archive" {
  name      = "log-archive"
  email     = var.log_archive_email
  parent_id = aws_organizations_organizational_unit.security.id

  tags = {
    Environment = "log-archive"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_organizations_account" "workload_dev" {
  name      = "workload-dev"
  email     = var.workload_dev_email
  parent_id = aws_organizations_organizational_unit.workloads.id

  tags = {
    Environment = "dev"
  }

  lifecycle {
    prevent_destroy = true
  }
}

data "aws_caller_identity" "workload_dev" {
  provider = aws.workload_dev
}