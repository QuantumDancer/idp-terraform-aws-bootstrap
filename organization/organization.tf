import {
  to = aws_organizations_organization.this
  identity = {
    id = var.organization_id
  }
}

resource "aws_organizations_organization" "this" {
  aws_service_access_principals = [
    "cloudtrail.amazonaws.com",
    "iam.amazonaws.com",
    "sso.amazonaws.com",
    "member.org.stacksets.cloudformation.amazonaws.com"
  ]

  enabled_policy_types = [
    "SERVICE_CONTROL_POLICY"
  ]

  feature_set = "ALL"
}

# Enable centralized root user access management
# This allows the management account to:
# - Remove root credentials from member accounts (DEV/PROD)
# - Perform privileged tasks without member account root credentials
# - Enable/disable root access recovery as needed
resource "aws_iam_organizations_features" "root_access_management" {
  enabled_features = [
    "RootCredentialsManagement",
    "RootSessions"
  ]

  depends_on = [aws_organizations_organization.this]
}
