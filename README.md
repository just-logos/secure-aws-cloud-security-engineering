# secure-aws-cloud-security-engineering
A Terraform-managed, security-focused AWS multi-account foundation. I'm building it from scratch to learn cloud security engineering hands-on: every resource is written by hand, and every decision is documented so I can explain it and troubleshoot it.

## Prerequisites
- Terraform 1.11 or newer (required for native S3 state locking)
- AWS CLI v2, signed in with `aws login`
- A `terraform.tfvars` file in each stack that needs one (see `terraform.tfvars.example` in that stack). These files are gitignored because they hold values I keep out of the repo, like email addresses.

## Repository Layout
- `bootstrap/` - creates the S3 bucket that stores Terraform state for every other stack
- `org/` - AWS Organizations, OUs, and member accounts
- `identity/` - IAM Identity Center: groups, users, permission sets, and account assignments
- `modules/` - reusable Terraform modules shared by the stacks
- `scratch/` - a throwaway stack for testing Terraform behavior (apply/destroy, state locking). It is gitignored and never committed.

Each stack folder is its own Terraform root with its own state file.

## Build Order
Each stack depends on the one before it, so the order matters:
1. `bootstrap/` - state bucket (must exist before any other stack can use a remote backend)
2. `org/` - organization, OUs, and member accounts (Identity Center and everything after it needs these)
3. `identity/` - Identity Center, then permission sets, then assignments
4. Later stacks (guardrails, logging, network, pipeline) are built on top of these

## Terraform Remote Backend
- Terraform initializes its backend before it plans or applies anything, so the state bucket must already exist when `terraform init` runs. A backend configuration therefore cannot create its own bucket.
- Workaround: a completely isolated `bootstrap/` directory contains only the code needed to build the state bucket. Its outputs (bucket name and region) are then copied into the backend configuration of each stack.
- Backend blocks cannot reference variables or outputs, so those values are written as literal text. Each stack uses its own state `key` (for example `org/terraform.tfstate`) so the state files do not collide.
- State locking uses S3's native lock file (`use_lockfile = true`), so no DynamoDB table is needed.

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

### Bootstrap State
The bootstrap stack's own state also lives in the bucket it creates (`bootstrap/terraform.tfstate`). I migrated it with `terraform init -migrate-state`. I chose this over keeping a local copy because a single file on my laptop was the bigger risk, and it matches how every other stack works.

The tradeoff is that the bucket now holds the state that describes it:
- If I lock myself out of the bucket, Terraform can't read its state to fix it.
- To rebuild or destroy the bucket, I have to migrate the state back to local first.
- Versioning, `prevent_destroy`, and a backup copy of the state reduce the risk.

## Access and Identity
- The root user is break-glass only and is never used for Terraform or day-to-day work. It has MFA and no access keys.
- The root user was used only to create a temporary IAM admin user (`AWSLabAdmin`) with `AdministratorAccess` and a passkey for MFA. It signs in with `aws login`, so no long-lived access keys exist.
- This is a deliberate, temporary exception for the bootstrap process. It is retired once IAM Identity Center is configured and Terraform runs on short-lived SSO sessions, not merely once AWS Organizations is enabled.

## Organization Stack (`org/`)
Creates the organization and the accounts inside it.

**Organization settings**
- Feature set `ALL`, so governance features are available and not just consolidated billing.
- The service control policy (SCP) type is enabled, so guardrails can be attached later.
- Trusted service access is enabled for CloudTrail, Config, GuardDuty, Security Hub, and IAM Identity Center. This lets those services work across the organization. It is set once in code so it does not drift from a console change later.
- The organization has `prevent_destroy` set.

**Organizational units**
- `Security` - holds the log-archive account. Rules here focus on protecting logs from tampering.
- `Workloads` - holds accounts where things get built. Rules here focus on limits like allowed regions and services.
- Separate OUs let policies be attached once and inherited by every account inside, and keep security accounts isolated from workload accounts.

**Member accounts**
- `log-archive` (Security OU) - will hold centralized audit logs.
- `workload-dev` (Workloads OU) - where the workload infrastructure is built.
- Account emails are kept in a gitignored `terraform.tfvars`, with a committed `terraform.tfvars.example` showing the format.
- Both accounts have `prevent_destroy` because closing an account is slow and limited by AWS.
- Each account overrides the default `Environment` tag so it does not inherit `management`.

**Cross-account access**
AWS creates an `OrganizationAccountAccessRole` in each new member account that trusts the management account and has full admin permissions. Terraform assumes this role through an aliased provider. I verified it with a read-only `aws_caller_identity` lookup that returns the member account's ID and an assumed-role ARN. This role is a powerful back door, so the normal route in is Identity Center, and the role is something to guard and restrict later.

## Identity Stack (`identity/`)
Replaces `AWSLabAdmin` with short-lived, least-privilege human access through IAM Identity Center.
- Identity Center is an organization instance in a single Region (`us-east-1`). I did not enable multi-Region replication because it requires a customer-managed multi-Region KMS key, and the added resilience is not worth the extra complexity for this project.
- A `platform-admins` group, my SSO user, and a group membership. My email address is passed in through a gitignored variable.
- Access is assigned to groups, not individual users, so adding or removing a person is one membership change.

**Permission sets**

| Permission set | Managed policy | Session length | Purpose |
|---|---|---|---|
| Admin | AdministratorAccess | 1 hour | Building and changing infrastructure |
| ReadOnly | ViewOnlyAccess | 3 hours | Viewing and verifying resources |
| SecurityAudit | SecurityAudit | 3 hours | Reviewing security configuration |

I chose `ViewOnlyAccess` over `ReadOnlyAccess` for the read-only set because it shows what exists and how it is configured without being able to read the data inside resources. If a legitimate check is blocked, I will revisit it.

**Account assignments**

AAn assignment connects three things: a group (who), a permission set (what), and an account (where). `platform-admins` has these assignments:

| | management | log-archive | workload-dev |
|---|---|---|---|
| Admin | yes | no | yes |
| ReadOnly | no | no | yes |
| SecurityAudit | yes | yes | yes |

- Admin is only where Terraform needs to change things. `log-archive` has no Admin because it holds audit logs and I want it hard to tamper with.
- SecurityAudit is on every account so I can review security settings without an Admin session. I use it on `log-archive` because that account's job is protecting logs, and SecurityAudit shows how things are secured.
- Neither ViewOnlyAccess nor SecurityAudit can read the contents of log files, so I'll probably need a custom read-only permission set when I build centralized logging.

Account IDs are looked up from Organizations by name, except the management account, which uses the organization's management account ID so a rename can't break it. I verified all of this by signing in to the access portal and checking that each account shows only the roles I expected.

## Organization Management Account
The AWS Organizations management account is reserved for organization-level administration and billing. Workloads and application resources are not deployed in this account.

Tasks intentionally retained in the management account:
- AWS Organizations administration
- Account creation and organizational structure
- Service Control Policy (SCP) management
- IAM Identity Center administration
- Organization-level CloudTrail trail (planned)
- Billing and AWS Budgets
- Root user security tasks

Workloads, application infrastructure, and day-to-day administrative operations are performed in member accounts. SCPs do not apply to the management account, which is why it is kept nearly empty.

## Tagging
Every stack sets the same default tags on its AWS provider: `Project`, `ManagedBy`, `Stack`, `Environment`, and `Repository`. `Stack` is the name of the Terraform stack, and `Environment` is the role of the account the stack runs in. Not every resource supports tags, so some will not show them.

## Cost Notes
The state bucket, Organizations, SCPs, and Identity Center cost close to nothing. The costs to watch later are interface VPC endpoints (billed hourly), EC2 instances, KMS keys, and GuardDuty, Config, and Security Hub (which scale with usage). A low-threshold AWS Budget and a zero-spend budget are set on the management account.

## Status
- Done: bootstrap stack and remote state, organization, OUs, both member accounts, cross-account role assumption, Identity Center, group, user, permission sets, account assignments
- In progress: running Terraform through SSO and retiring `AWSLabAdmin`
- Next: SCP guardrails, centralized logging and GuardDuty, private network, CI/CD with GitHub OIDC, security investigation, Python automation

## Known Limitations
- The management account's permission model still depends on `AWSLabAdmin` until Terraform is running on SSO.
- The `OrganizationAccountAccessRole` in member accounts is broader than it needs to be and should be restricted.
- Terraform state is protected by a private encrypted bucket, but it can still contain sensitive values.