# ============================================================================
# Identity Store Groups
# ============================================================================
#
# These groups organize users for permission set assignments.
# Users will be added manually via IAM Identity Center console.
# Terraform manages groups only, NOT individual users.

resource "aws_identitystore_group" "organization_admins" {
  identity_store_id = local.identity_store_id
  display_name      = "OrganizationAdmins"
  description       = "Organization administrators with full access to Management account"
}

resource "aws_identitystore_group" "platform_engineers" {
  identity_store_id = local.identity_store_id
  display_name      = "PlatformEngineers"
  description       = "Platform engineering team with full access to DEV and PROD accounts"
}

resource "aws_identitystore_group" "read_only_users" {
  identity_store_id = local.identity_store_id
  display_name      = "ReadOnlyUsers"
  description       = "Read-only access to all accounts for auditing and cost visibility"
}

# ============================================================================
# Permission Sets
# ============================================================================
#
# Permission sets define what actions users can perform when they assume
# the role in an AWS account. They are assigned to groups and accounts.

# ----------------------------------------------------------------------------
# OrganizationAdmin - Management Account Only
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_permission_set" "organization_admin" {
  name             = "OrganizationAdmin"
  description      = "Full access to Management account for organization-level operations"
  instance_arn     = local.sso_instance_arn
  session_duration = "PT4H" # 4 hours in ISO-8601 format

  tags = {
    Name = "OrganizationAdmin"
  }
}

# ----------------------------------------------------------------------------
# PlatformEngineer - DEV and PROD Accounts
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_permission_set" "platform_engineer" {
  name             = "PlatformEngineer"
  description      = "Full infrastructure access for platform engineering team"
  instance_arn     = local.sso_instance_arn
  session_duration = "PT4H" # 4 hours in ISO-8601 format

  tags = {
    Name = "PlatformEngineer"
  }
}

# ----------------------------------------------------------------------------
# ReadOnly - All Accounts
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_permission_set" "read_only" {
  name             = "ReadOnly"
  description      = "Read-only access for auditing and cost visibility"
  instance_arn     = local.sso_instance_arn
  session_duration = "PT4H" # 4 hours in ISO-8601 format

  tags = {
    Name = "ReadOnly"
  }
}

# ============================================================================
# Managed Policy Attachments
# ============================================================================
#
# Attach AWS managed policies to permission sets.
# SCPs provide guardrails, so AdministratorAccess is safe for workload accounts.

# ----------------------------------------------------------------------------
# OrganizationAdmin - AdministratorAccess
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_managed_policy_attachment" "organization_admin" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.organization_admin.arn
  managed_policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# ----------------------------------------------------------------------------
# PlatformEngineer - AdministratorAccess
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_managed_policy_attachment" "platform_engineer" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.platform_engineer.arn
  managed_policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# ----------------------------------------------------------------------------
# ReadOnly - ReadOnlyAccess
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_managed_policy_attachment" "read_only" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.read_only.arn
  managed_policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# ============================================================================
# Account Assignments
# ============================================================================
#
# Assigns permission sets to groups for specific AWS accounts.
# When a user in the group accesses the account, they assume the
# role created by the permission set.
#
# Role naming pattern (auto-created by AWS):
# - arn:aws:iam::<account-id>:role/aws-reserved/sso.amazonaws.com/<region>/AWSReservedSSO_<PermissionSetName>_<random-id>

# ----------------------------------------------------------------------------
# OrganizationAdmin - Management Account
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_account_assignment" "organization_admin_management" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.organization_admin.arn

  principal_id   = aws_identitystore_group.organization_admins.group_id
  principal_type = "GROUP"

  target_id   = local.management_account_id
  target_type = "AWS_ACCOUNT"
}

# ----------------------------------------------------------------------------
# PlatformEngineer - DEV Account
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_account_assignment" "platform_engineer_dev" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.platform_engineer.arn

  principal_id   = aws_identitystore_group.platform_engineers.group_id
  principal_type = "GROUP"

  target_id   = local.dev_account_id
  target_type = "AWS_ACCOUNT"
}

# ----------------------------------------------------------------------------
# PlatformEngineer - PROD Account
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_account_assignment" "platform_engineer_prod" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.platform_engineer.arn

  principal_id   = aws_identitystore_group.platform_engineers.group_id
  principal_type = "GROUP"

  target_id   = local.prod_account_id
  target_type = "AWS_ACCOUNT"
}

# ----------------------------------------------------------------------------
# ReadOnly - Management Account
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_account_assignment" "read_only_management" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.read_only.arn

  principal_id   = aws_identitystore_group.read_only_users.group_id
  principal_type = "GROUP"

  target_id   = local.management_account_id
  target_type = "AWS_ACCOUNT"
}

# ----------------------------------------------------------------------------
# ReadOnly - DEV Account
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_account_assignment" "read_only_dev" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.read_only.arn

  principal_id   = aws_identitystore_group.read_only_users.group_id
  principal_type = "GROUP"

  target_id   = local.dev_account_id
  target_type = "AWS_ACCOUNT"
}

# ----------------------------------------------------------------------------
# ReadOnly - PROD Account
# ----------------------------------------------------------------------------

resource "aws_ssoadmin_account_assignment" "read_only_prod" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.read_only.arn

  principal_id   = aws_identitystore_group.read_only_users.group_id
  principal_type = "GROUP"

  target_id   = local.prod_account_id
  target_type = "AWS_ACCOUNT"
}
