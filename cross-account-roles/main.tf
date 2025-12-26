# ============================================================================
# CloudFormation StackSet - TerraformExecutionRole
# ============================================================================
#
# This StackSet deploys the TerraformExecutionRole to all member accounts in
# the NonProd and Prod OUs. It uses service-managed permissions, which means:
# - No need for OrganizationAccountAccessRole to exist beforehand
# - AWS Organizations handles the deployment via trusted access
# - Works around the SCP that denies root user actions
# - Auto-deploys to new accounts added to target OUs
#
# See: https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/stacksets-orgs-associate-stackset-with-org.html

resource "aws_cloudformation_stack_set" "terraform_execution_role" {
  name             = "TerraformExecutionRole"
  description      = "Deploys TerraformExecutionRole to member accounts for Terraform infrastructure provisioning"
  permission_model = "SERVICE_MANAGED"

  # Auto-deployment: automatically deploy to new accounts added to target OUs
  auto_deployment {
    enabled                          = true
    retain_stacks_on_account_removal = false # Clean up when accounts leave OUs
  }

  # Managed execution: enables concurrent operations for faster deployment
  managed_execution {
    active = true
  }

  capabilities = ["CAPABILITY_NAMED_IAM"]

  # Parameters passed to the CloudFormation template
  parameters = {
    ManagementAccountId = var.management_account_id
    Region              = var.aws_region
  }

  # CloudFormation template that creates the IAM role
  template_body = file("${path.module}/templates/TerraformExecutionRole.yaml")

  # Operation preferences for deployment
  operation_preferences {
    max_concurrent_count    = 10
    failure_tolerance_count = 1
    region_concurrency_type = "PARALLEL"
  }

  tags = {
    Name      = "TerraformExecutionRole-StackSet"
    ManagedBy = "Terraform"
    Module    = "cross-account-roles"
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes = [
      administration_role_arn # AWS-managed for SERVICE_MANAGED StackSets
    ]
  }
}

# ============================================================================
# Deploy StackSet Instances to OUs
# ============================================================================
#
# This deploys the StackSet to all accounts in the NonProd and Prod OUs.
# With auto_deployment enabled, new accounts added to these OUs will
# automatically receive the TerraformExecutionRole.

resource "aws_cloudformation_stack_instances" "terraform_execution_role" {
  stack_set_name = aws_cloudformation_stack_set.terraform_execution_role.name

  # Target NonProd and Prod OUs
  deployment_targets {
    organizational_unit_ids = [
      data.terraform_remote_state.organization.outputs.nonprod_ou_id,
      data.terraform_remote_state.organization.outputs.prod_ou_id
    ]
  }

  # Deploy to primary region only (IAM roles are global)
  regions = [var.aws_region]

  operation_preferences {
    max_concurrent_count    = 10
    failure_tolerance_count = 1
    region_concurrency_type = "PARALLEL"
  }

  lifecycle {
    create_before_destroy = true
  }
}
