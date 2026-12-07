data "aws_organizations_organization" "org" {

}

locals {
  account_ids_by_name = { for account in data.aws_organizations_organization.org.accounts : account.name => account.id if account.state == "ACTIVE" }
}