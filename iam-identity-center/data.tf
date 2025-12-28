# ============================================================================
# IAM Identity Center Instance
# ============================================================================
#
# This data source retrieves the SSO Instance ARN and Identity Store ID
# IAM Identity Center must be manually enabled before running Terraform

data "aws_ssoadmin_instances" "this" {}

# ============================================================================
# Remote State - Organization Module
# ============================================================================
#
# Reference organization module outputs for account IDs

data "terraform_remote_state" "organization" {
  backend = "http"

  config = {
    address  = "${var.gitlab_url}/api/v4/projects/${var.gitlab_project_id}/terraform/state/organization"
    username = "terraform"
    password = var.gitlab_token
  }
}

# ============================================================================
# Local Values
# ============================================================================

locals {
  sso_instance_arn  = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]

  # Account IDs from organization module
  management_account_id = var.management_account_id
  dev_account_id        = data.terraform_remote_state.organization.outputs.dev_account_id
  prod_account_id       = data.terraform_remote_state.organization.outputs.prod_account_id
}
