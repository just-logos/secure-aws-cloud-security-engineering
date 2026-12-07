resource "aws_ssoadmin_permission_set" "admin" {
  name             = "Admin"
  description      = "Full administrative access for building and changing infrastructure"
  instance_arn     = local.sso_instance_arn
  session_duration = "PT1H"
}

resource "aws_ssoadmin_permission_set" "readonly" {
  name             = "ReadOnly"
  description      = "Read-only access for viewing and verifying resources without changing anything"
  instance_arn     = local.sso_instance_arn
  session_duration = "PT3H"
}

resource "aws_ssoadmin_permission_set" "securityaudit" {
  name             = "SecurityAudit"
  description      = "Read access to security configuration, for reviewing and investigating an account"
  instance_arn     = local.sso_instance_arn
  session_duration = "PT3H"
}

resource "aws_ssoadmin_managed_policy_attachment" "admin_policy" {
  instance_arn       = local.sso_instance_arn
  managed_policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
  permission_set_arn = aws_ssoadmin_permission_set.admin.arn
}

resource "aws_ssoadmin_managed_policy_attachment" "readonly_policy" {
  instance_arn       = local.sso_instance_arn
  managed_policy_arn = "arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"
  permission_set_arn = aws_ssoadmin_permission_set.readonly.arn
}

resource "aws_ssoadmin_managed_policy_attachment" "securityaudit_policy" {
  instance_arn       = local.sso_instance_arn
  managed_policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
  permission_set_arn = aws_ssoadmin_permission_set.securityaudit.arn
}