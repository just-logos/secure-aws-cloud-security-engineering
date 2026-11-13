terraform {
  required_version = "~>1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~>6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~>3.8"
    }
  }

  backend "s3" {
    bucket       = "state-8b4dd04a39ff9963-us-east-1"
    key          = "bootstrap/terraform.tfstate"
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
      Stack       = "bootstrap"
      Environment = "management"
      Repository  = "secure-aws-cloud-security-engineering"
    }
  }
}