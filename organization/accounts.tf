# AWS Accounts for DEV and PROD environments
#
# These accounts are created within the AWS Organization and placed in their
# respective Organizational Units (NonProd and Prod).
#
# Each account requires a unique email address.
#
# Recommendation: Use email aliases (e.g., your-email+idp-dev@domain.com)
#
# Documentation:
# - https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_account

# DEV Account - Development and testing environment
resource "aws_organizations_account" "dev" {
  name  = "idp-dev"
  email = var.dev_account_email

  parent_id = aws_organizations_organizational_unit.workloads_nonprod.id

  close_on_deletion          = false
  iam_user_access_to_billing = "DENY"
  role_name                  = "OrganizationAccountAccessRole"

  tags = {
    Name = "idp-dev"
  }

  lifecycle {
    # AWS does not allow reading role_name after account creation (API limitation)
    # This prevents Terraform from attempting to update it on subsequent runs
    ignore_changes = [role_name]
  }
}

# PROD Account - Production environment
resource "aws_organizations_account" "prod" {
  name  = "idp-prod"
  email = var.prod_account_email

  parent_id = aws_organizations_organizational_unit.workloads_prod.id

  close_on_deletion          = false
  iam_user_access_to_billing = "DENY"
  role_name                  = "OrganizationAccountAccessRole"

  tags = {
    Name = "idp-prod"
  }

  lifecycle {
    ignore_changes = [role_name]
  }
}
