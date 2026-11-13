# secure-aws-cloud-security-engineering
A Terraform-managed, security-focused AWS multi-account foundation.

## Prerequisites
- Terraform 1.11 or newer (required for native S3 state locking)
- AWS CLI v2, signed in with `aws login`

## Repository Layout
- `bootstrap/` - creates the S3 bucket that stores Terraform state for every other stack
- `org/` - AWS Organizations, OUs, and member accounts
- `modules/` - reusable Terraform modules shared by the stacks

## Terraform Remote Backend
- Terraform initializes its backend before it plans or applies anything, so the state bucket must already exist when `terraform init` runs. A backend configuration therefore cannot create its own bucket.
- Workaround: a completely isolated `bootstrap/` directory contains only the code needed to build the state bucket. Its outputs (bucket name and region) are then copied into the backend configuration of each stack.
- Backend blocks cannot reference variables or outputs, so those values are written as literal text. Each stack uses its own state `key` so the state files do not collide.

## Bootstrap Stack
Creates the Terraform state bucket with:
- Versioning enabled
- Default encryption (AES256)
- All four S3 public access block settings enabled
- A bucket policy that denies any request not made over TLS
- Bucket owner enforced ownership (ACLs disabled)
- A random suffix so the bucket name is globally unique

Usage:
```
cd bootstrap
terraform init
terraform plan -out=tfplan
terraform apply tfplan
terraform output
```
 
Outputs: `state_bucket_name`, `state_bucket_arn`, `state_bucket_region`.

## Access and Identity
- The root user is break-glass only and is never used for Terraform or day-to-day work.
- The root user was used only to create a temporary IAM admin user (`AWSLabAdmin`) with `AdministratorAccess` and a passkey for MFA. It signs in with `aws login`, so no long-lived access keys exist.
- This is a deliberate, temporary exception for the bootstrap process. It is retired once IAM Identity Center is configured and Terraform runs on short-lived SSO sessions, not merely once AWS Organizations is enabled.

## Organization Management Account
The AWS Organizations management account is reserved for organization-level administration and billing. Workloads and application resources are not deployed in this account.
 
Tasks intentionally retained in the management account:
- AWS Organizations administration
- Account creation and organizational structure
- Service Control Policy (SCP) management
- IAM Identity Center administration
- Organization-level CloudTrail trail
- Billing and AWS Budgets
- Root user security tasks

Workloads, application infrastructure, and day-to-day administrative operations are performed in member accounts.