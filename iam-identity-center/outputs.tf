# ============================================================================
# Outputs
# ============================================================================
#
# Outputs needed for cross-account-roles module update and documentation

output "sso_instance_arn" {
  description = "ARN of the IAM Identity Center instance"
  value       = local.sso_instance_arn
}

output "identity_store_id" {
  description = "ID of the Identity Store"
  value       = local.identity_store_id
}

# ----------------------------------------------------------------------------
# Permission Set ARNs
# ----------------------------------------------------------------------------

output "organization_admin_permission_set_arn" {
  description = "ARN of OrganizationAdmin permission set"
  value       = aws_ssoadmin_permission_set.organization_admin.arn
}

output "platform_engineer_permission_set_arn" {
  description = "ARN of PlatformEngineer permission set"
  value       = aws_ssoadmin_permission_set.platform_engineer.arn
}

output "read_only_permission_set_arn" {
  description = "ARN of ReadOnly permission set"
  value       = aws_ssoadmin_permission_set.read_only.arn
}

# ----------------------------------------------------------------------------
# Group IDs
# ----------------------------------------------------------------------------

output "organization_admins_group_id" {
  description = "ID of OrganizationAdmins group"
  value       = aws_identitystore_group.organization_admins.group_id
}

output "platform_engineers_group_id" {
  description = "ID of PlatformEngineers group"
  value       = aws_identitystore_group.platform_engineers.group_id
}

output "read_only_users_group_id" {
  description = "ID of ReadOnlyUsers group"
  value       = aws_identitystore_group.read_only_users.group_id
}

# ----------------------------------------------------------------------------
# Role ARN Pattern for Documentation
# ----------------------------------------------------------------------------

output "platform_engineer_role_arn_pattern" {
  description = "ARN pattern for PlatformEngineer roles in member accounts (for TerraformExecutionRole trust policy)"
  value       = "arn:aws:iam::${local.management_account_id}:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_PlatformEngineer_*"
}
