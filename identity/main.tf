data "aws_ssoadmin_instances" "sso_instance" {}

locals {
  identity_store_id = tolist(data.aws_ssoadmin_instances.sso_instance.identity_store_ids)[0]
  sso_instance_arn  = tolist(data.aws_ssoadmin_instances.sso_instance.arns)[0]
}

resource "aws_identitystore_group" "platform_admins" {
  display_name      = "platform-admins"
  description       = "Admin Group"
  identity_store_id = local.identity_store_id
}

resource "aws_identitystore_user" "user" {
  identity_store_id = local.identity_store_id
  display_name      = "Kevin"
  user_name         = "kzheng"

  name {
    given_name  = "Kevin"
    family_name = "Zheng"
  }

  emails {
    value   = var.admin_email
    primary = true
  }
}

resource "aws_identitystore_group_membership" "group_membership" {
  identity_store_id = local.identity_store_id
  group_id          = aws_identitystore_group.platform_admins.group_id
  member_id         = aws_identitystore_user.user.user_id
}