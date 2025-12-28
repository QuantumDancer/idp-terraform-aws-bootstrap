# ============================================================================
# AWS Organization
# ============================================================================

output "organization_id" {
  description = "AWS Organization ID"
  value       = aws_organizations_organization.this.id
}

output "organization_arn" {
  description = "ARN of the AWS Organization"
  value       = aws_organizations_organization.this.arn
}

output "organization_root_id" {
  description = "Root ID of the AWS Organization"
  value       = aws_organizations_organization.this.roots[0].id
}

# ============================================================================
# Organizational Units
# ============================================================================

output "workloads_ou_id" {
  description = "Workloads OU ID"
  value       = aws_organizations_organizational_unit.workloads.id
}

output "nonprod_ou_id" {
  description = "NonProd OU ID (for DEV and other non-production accounts)"
  value       = aws_organizations_organizational_unit.workloads_nonprod.id
}

output "prod_ou_id" {
  description = "Prod OU ID (for PROD and other production accounts)"
  value       = aws_organizations_organizational_unit.workloads_prod.id
}

# ============================================================================
# DEV Account
# ============================================================================

output "dev_account_id" {
  description = "AWS Account ID for DEV environment"
  value       = aws_organizations_account.dev.id
}

output "dev_account_arn" {
  description = "ARN of DEV account"
  value       = aws_organizations_account.dev.arn
}

# ============================================================================
# PROD Account
# ============================================================================

output "prod_account_id" {
  description = "AWS Account ID for PROD environment"
  value       = aws_organizations_account.prod.id
}

output "prod_account_arn" {
  description = "ARN of PROD account"
  value       = aws_organizations_account.prod.arn
}
