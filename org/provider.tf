terraform {
  required_version = "~>1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~>6.0"
    }
  }

  backend "s3" {
    bucket       = "state-8b4dd04a39ff9963-us-east-1"
    key          = "org/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "secure-aws-cloud-security-engineering"
      ManagedBy   = "terraform"
      Stack       = "org"
      Environment = "management"
      Repository  = "secure-aws-cloud-security-engineering"
    }
  }
}

provider "aws" {
  alias = "workload_dev"

  region = var.region

  assume_role {
    role_arn     = "arn:aws:iam::${aws_organizations_account.workload_dev.id}:role/OrganizationAccountAccessRole"
    session_name = "CROSS_ACC_TEST"
  }
}