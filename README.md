# idp-terraform-aws-bootstrap

Cost-optimized AWS landing zone for my hobby Internal Developer Platform (IDP) reference implementation.

## Overview

This project provides the foundational AWS Organization structure and identity management for an IDP based on Kubernetes/EKS.
The landing zone is designed to be long-lived while workloads (EKS clusters, databases) are ephemeral and managed by a separate terraform project.

### Key Features

- **3-Account AWS Organization**: Management, DEV, and PROD accounts
- **Cost-Optimized**: ~$3/month for landing zone base (CloudTrail + CloudWatch)
- **GitLab State Backend**: Uses private GitLab instance (no AWS S3/DynamoDB costs)
- **Ephemeral Workloads**: Resources in DEV and PROD accounts are ephemeral
- **Infrastructure as Code**: CloudFormation for bootstrap, Terraform for everything else

## Getting started

### Step 1: Initial AWS Setup

#### Step 1.1: Enable MFA on Root Account

1. Log in to the AWS Console as root user
2. Navigate to IAM -> Dashboard -> Security Recommendations
3. Click "Add MFA" for root user
4. Follow the wizard to set up an MFA device (Authenticator app or hardware token)
5. Verify MFA is working

#### Step 1.2 Enable IAM Identity Center

1. Navigate to IAM Identity Center
2. Make sure you are in the correct region. I've chosen `eu-central-1` (Frankfurt).
3. Click on "Enbale".

**Note: Originally, I've wanted to create the IAM Identity Center in eu-central-2 (Zurich).**
**I've encountered some issues with this, because this is an opt-in region, and I couldn't figure out how to automatically opt in to this region in the workload accounts.**
**Without opt in, permission sets would not deploy in the workload accounts.**
**Therefore, I've deployed everything in the eu-central-1 (Frankfurt) region, which is a default region.**

#### Step 1.3 Create IAM Identity Center User

1. Go to IAM Identity Center console
2. Users → Add user:
   - Username: your email or name
   - Email: your email
   - First/Last name
   - Send email with password setup instructions (or set password manually)
3. Permission sets → Create permission set:
   - Use "AdministratorAccess" predefined set
4. AWS accounts → Assign users:
   - Select your account -> Assign users or groups
   - Select your new user
   - Select "AdministratorAccess" permission set

#### Step 1.4: Configure AWS CLI with Administrator Access

Add the following configurtion to `~/.aws/config`

```ini
[sso-session idp]
sso_start_url = <AWS access portal URL>
sso_region = eu-central-1
sso_registration_scopes = sso:account:access

[profile idp-personal-account]
sso_session = idp
sso_account_id = <management-account-id>
sso_role_name = AdministratorAccess
region = eu-central-1
output = json
```

Then, run

```bash
aws sso login --profile idp-personal-account
```

Test credentials with

```bash
aws sts get-caller-identity --profile idp-personal-account

```

Expected output:

```json
{
  "UserId": "ABCDEFGHIJKLMNOPQRSTU:UserName",
  "Account": "123456789012",
  "Arn": "arn:aws:sts::123456789012:assumed-role/AWSReservedSSO_AdministratorAccess_1234567890abcdef/UserName"
}
```

### Step 1.5: Note Your Account ID

```bash
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --profile idp-personal-account --query Account --output text)
echo "Management Account ID: $AWS_ACCOUNT_ID"
```

### Phase 2: CloudFormation Bootstrap

#### Step 2.1: Deploy TerraformExecutionRole Role

```bash
cd bootstrap/

# Deploy CloudFormation stack
aws cloudformation create-stack \
  --profile idp-personal-account \
  --stack-name terraform-bootstrap \
  --template-body file://TerraformExecutionRole.yaml \
  --parameters ParameterKey=AccountId,ParameterValue=$AWS_ACCOUNT_ID \
  --capabilities CAPABILITY_NAMED_IAM

# Wait for stack creation (takes ~2 minutes)
aws cloudformation wait stack-create-complete \
  --profile idp-personal-account \
  --stack-name terraform-bootstrap

# Verify stack creation
aws cloudformation describe-stacks \
  --profile idp-personal-account \
  --stack-name terraform-bootstrap \
  --query 'Stacks[0].StackStatus' \
  --output text
```

Expected output: `CREATE_COMPLETE`

#### Step 2.2: Verify TerraformExecutionRole Role

```bash
# Get role ARN
aws cloudformation describe-stacks \
  --profile idp-personal-account \
  --stack-name terraform-bootstrap \
  --query 'Stacks[0].Outputs[?OutputKey==`TerraformExecutionRoleArn`].OutputValue' \
  --output text
```

Expected output: `arn:aws:iam::123456789012:role/TerraformExecutionRole`

#### Step 2.3: Test Assuming TerraformExecutionRole Role

Add the following configuration to `~/.aws/config`:

```ini
[profile idp-management-terraform]
role_arn = arn:aws:iam::<management-account-id>:role/TerraformExecutionRole
source_profile = idp-personal-account
region = eu-central-1
output = json
```

Test role assumption

```bash
aws sts get-caller-identity --profile idp-management-terraform
```

Expected output:

```json
{
  "UserId": "AIDACKCEVSQ6C2EXAMPLE:botocore-session-1234567890",
  "Account": "887675945040",
  "Arn": "arn:aws:sts::123456789012:assumed-role/TerraformExecutionRole/botocore-session-123456790"
}
```

**From now on, use `--profile idp-management-terraform` for all AWS CLI commands.**

### Step 3: GitLab Setup

#### Step 3.1: Create GitLab Project

1. Log in to your GitLab instance
2. Create a new project
3. Note the project ID (Settings → General → Project ID)

#### Step 3.2: Create Project Access Token

1. Navigate to your GitLab project → Settings → Access Tokens
2. Create a new token:
   - Token name: `Terraform State Backend`
   - Role: `Maintainer`
   - Scopes: `api`
3. Create token and save it securely

#### Step 3.3: Export GitLab Environment Variables

```bash
# Add to ~/.env for persistence
export GITLAB_URL="https://gitlab.homelab.local"
export GITLAB_PROJECT_ID="123"  # Your project ID
export GITLAB_TOKEN="glpat-xxxxxxxxxxxx"  # Your project access token

# Source env file
source ~/.env
```

#### Step 3.4: Test GitLab API Access

```bash
curl -H "PRIVATE-TOKEN: $GITLAB_TOKEN" "$GITLAB_URL/api/v4/projects/$GITLAB_PROJECT_ID"
```

Expected: JSON response with project details

### Step 4: Deploy Organization Module

The organization module creates the AWS Organization structure, organizational units (OUs), member accounts (DEV and PROD), service control policies (SCPs), and budget alerts.

#### Step 4.1: Configure Terraform Variables

Navigate to the organization module directory:

```bash
cd organization/
```

Copy the example variables file and configure it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
# AWS Organization
organization_id = "o-xxxxxxxxxx"

# AWS region configuration
aws_region = "eu-central-1"  # Frankfurt (choose your preferred region)

# Account email addresses (must be unique)
dev_account_email  = "aws-idp-dev@yourdomain.com"
prod_account_email = "aws-idp-prod@yourdomain.com"

# Budget alerts
budget_notification_email = "aws-idp-management@yourdomain.com"
dev_budget_limit          = 20   # CHF per month
prod_budget_limit         = 50   # CHF per month
```

**Get your organization ID:**

```bash
aws organizations describe-organization \
  --profile idp-management-terraform \
  --query 'Organization.Id' \
  --output text
```

#### Step 4.2: Initialize Terraform with GitLab Backend

Run the initialization script:

```bash
./terraform_init.sh
```

#### Step 4.4: Review and apply the Configuration

```bash
terraform plan
terraform apply
```

#### Step 4.5: Verify Organization Structure

Verify the organization was created successfully:

```bash
# List all accounts
aws organizations list-accounts \
  --profile idp-management-terraform \
  --query 'Accounts[*].[Name,Id,Status]' \
  --output table

# List organizational units (root level - should show only Workloads)
ROOT_ID=$(aws organizations list-roots --profile idp-management-terraform --query 'Roots[0].Id' --output text)
echo "Root level OUs:"
aws organizations list-organizational-units-for-parent \
  --profile idp-management-terraform \
  --parent-id $ROOT_ID \
  --query 'OrganizationalUnits[*].[Name,Id]' \
  --output table

# List OUs under Workloads (should show NonProd and Prod)
WORKLOADS_OU_ID=$(aws organizations list-organizational-units-for-parent \
  --profile idp-management-terraform \
  --parent-id $ROOT_ID \
  --query 'OrganizationalUnits[?Name==`Workloads`].Id' \
  --output text)
echo "OUs under Workloads:"
aws organizations list-organizational-units-for-parent \
  --profile idp-management-terraform \
  --parent-id $WORKLOADS_OU_ID \
  --query 'OrganizationalUnits[*].[Name,Id]' \
  --output table

# List SCPs
aws organizations list-policies \
  --profile idp-management-terraform \
  --filter SERVICE_CONTROL_POLICY \
  --query 'Policies[*].[Name,Id,Description]' \
  --output table
```

Expected:

- 3 accounts: Management (root), idp-dev, idp-prod
- Root level OUs: Workloads
- OUs under Workloads: NonProd, Prod
- 8 SCPs: DenyLeaveOrganization, RegionRestriction, DenyRootUserActions, etc.

### Step 5: Deploy Cross-Account Roles Module

The cross-account-roles module deploys the TerraformExecutionRole to member accounts (DEV and PROD) using CloudFormation StackSets.
This role allows Terraform to provision infrastructure in the member accounts.

**Prerequisites:**

- Organization module must be deployed (Step 4 completed)
- Member accounts (idp-dev and idp-prod) must exist

#### Step 5.1: Configure Terraform Variables

Navigate to the cross-account-roles module directory:

```bash
cd ../cross-account-roles/
```

Copy the example variables file and configure it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
# AWS Configuration
aws_region            = "eu-central-1"
management_account_id = "123456789012"  # Your management account ID

# GitLab remote state to access upstream modules
gitlab_url        = "https://gitlab.homelab.local"
gitlab_project_id = "123"
gitlab_token      = "glpat-xxxxxxxxxxxx"
```

**Note:** The `management_account_id` should be the same as `$AWS_ACCOUNT_ID` from Step 1.5.

#### Step 5.2: Initialize Terraform with GitLab Backend

Run the initialization script:

```bash
./terraform_init.sh
```

This configures the GitLab HTTP backend with state name `cross-account-roles`.

#### Step 5.3: Review and Apply the Configuration

```bash
terraform plan
terraform apply
```

This will:

1. Create a CloudFormation StackSet named `TerraformExecutionRole`
2. Deploy stack instances to NonProd and Prod OUs
3. Create the `TerraformExecutionRole` IAM role in DEV and PROD accounts

#### Step 5.4: Verify StackSet Deployment

Check StackSet creation:

```bash
# Get StackSet details
aws cloudformation describe-stack-set \
  --profile idp-management-terraform \
  --stack-set-name TerraformExecutionRole \
  --query 'StackSet.[StackSetName,Status,Description]' \
  --output table
```

#### Step 5.5: Clean up manually configured accessAdministratorAccess

1. Add your user that you have created in Step 1.3 to the `OrganizationAdmins` and `PlatformEngineers` groups.
2. Remove the `AdministratorAccess` permission set from the management account.
3. Delete the `AdministratorAccess` permission set.

#### Step 5.6: Configure AWS CLI Profiles for Member Accounts

Update the profile for the management account and add profiles for DEV and PROD accounts in `~/.aws/config`:

```ini
# Management account - OrganizationAdmin role
[profile idp-management-platform]
sso_session = idp
sso_account_id = <management-account-id>
sso_role_name = OrganizationAdmin
region = eu-central-1

# DEV account - PlatformEngineer role
[profile idp-dev-platform]
sso_session = idp
sso_account_id = <dev-account-id>
sso_role_name = PlatformEngineer
region = eu-central-1

# PROD account - PlatformEngineer role
[profile idp-prod-platform]
sso_session = idp
sso_account_id = <prod-account-id>
sso_role_name = PlatformEngineer
region = eu-central-1
```

#### Step 5.7: Test Cross-Account Access

Verify Terraform can assume roles in member accounts:

```bash
# Test DEV account access
aws sts get-caller-identity --profile idp-dev-platform

# Test PROD account access
aws sts get-caller-identity --profile idp-prod-platform
```

Expected output for each:

```json
{
  "UserId": "AIDACKCEVSQ6C2EXAMPLE:botocore-session-1234567890",
  "Account": "123456789012",
  "Arn": "arn:aws:sts::123456789012:assumed-role/TerraformExecutionRole/botocore-session-1234567890"
}
```

#### Step 5.7: Verify IAM Role in Member Accounts

Check that the role exists with correct permissions:

```bash
# Check DEV account
aws iam get-role \
  --profile idp-dev-platform \
  --role-name $(aws sts get-caller-identity --profile idp-dev-platform --query 'Arn' --output text | cut -d'/' -f2) \
  --query 'Role.[RoleName,Description,MaxSessionDuration]' \
  --output table

# Check attached policies
aws iam list-attached-role-policies \
  --profile idp-dev-platform \
  --role-name $(aws sts get-caller-identity --profile idp-dev-platform --query 'Arn' --output text | cut -d'/' -f2) \
  --query 'AttachedPolicies[*].[PolicyName,PolicyArn]' \
  --output table
```

Expected:

- Role Name: `TerraformExecutionRole`
- Attached Policy: `AdministratorAccess`

### Step 6: Deploy CloudTrail Module

The cloudtrail module creates an organization-wide CloudTrail trail that logs API activity across all accounts in the organization.
This provides audit logging, security analysis, and compliance capabilities.

**Prerequisites:**

- Organization module must be deployed (Step 4 completed)

#### Step 6.1: Configure Terraform Variables

Navigate to the cloudtrail module directory:

```bash
cd ../cloudtrail/
```

Copy the example variables file and configure it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
# AWS Configuration
aws_region            = "eu-central-1"
management_account_id = "123456789012"  # Your management account ID

# CloudTrail Configuration
trail_name         = "idp-organization-trail"
s3_bucket_name     = "idp-cloudtrail-logs"
log_retention_days = 90
```

**Note:**

- The `management_account_id` should be the same as `$AWS_ACCOUNT_ID` from Step 1.5
- The management account ID is used as suffix for the S3 bucket name to ensure that it is globally unique

#### Step 6.2: Initialize Terraform with GitLab Backend

Run the initialization script:

```bash
./terraform_init.sh
```

This configures the GitLab HTTP backend with state name `cloudtrail`.

#### Step 6.3: Review and Apply the Configuration

```bash
terraform plan
terraform apply
```

This will:

1. Create an S3 bucket for CloudTrail logs with encryption and lifecycle policies
2. Create a CloudWatch Logs group for real-time log analysis
3. Create the organization trail that logs all management events
4. Configure log file validation for tamper detection

#### Step 6.4: Verify CloudTrail Deployment

Check that the trail was created successfully:

```bash
# Get trail status
aws cloudtrail get-trail-status \
  --profile idp-management-platform \
  --name idp-organization-trail \
  --query '[IsLogging,LatestDeliveryTime]' \
  --output table

# Describe the trail
aws cloudtrail describe-trails \
  --profile idp-management-platform \
  --trail-name-list idp-organization-trail \
  --query 'trailList[0].[Name,S3BucketName,IsMultiRegionTrail,IsOrganizationTrail]' \
  --output table
```

Expected:

- `IsLogging`: `true`
- `IsMultiRegionTrail`: `true`
- `IsOrganizationTrail`: `true`
- S3 bucket matches your configuration

#### Step 6.5: Verify Log Delivery

Wait 5-10 minutes for CloudTrail to start delivering logs, then verify:

```bash
# List log files in S3 bucket
aws s3 ls s3://idp-cloudtrail-logs-<account-id>/AWSLogs/ \
  --profile idp-management-platform \
  --recursive \
  --human-readable

# Check CloudWatch Logs
aws logs describe-log-streams \
  --profile idp-management-platform \
  --log-group-name /aws/cloudtrail/idp-organization-trail \
  --order-by LastEventTime \
  --descending \
  --max-items 5 \
  --query 'logStreams[*].[logStreamName,lastEventTime]' \
  --output table
```

### Step 7: Deploy Budget Module

The budget module creates AWS Budgets for all three accounts (Management, DEV, and PROD) with email notifications when spending exceeds defined thresholds.
This provides cost monitoring and alerts to prevent unexpected AWS charges.

**Prerequisites:**

- Organization module must be deployed (Step 4 completed)
- Cross-account-roles module must be deployed (Step 5 completed)

#### Step 7.1: Configure Terraform Variables

Navigate to the budget module directory:

```bash
cd ../budget/
```

Copy the example variables file and configure it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
# AWS Configuration
aws_region = "eu-central-1"

# Budget Configuration
budget_notification_email = "aws-budget-alerts@yourdomain.com"
management_budget_limit   = 10  # USD per month
dev_budget_limit          = 20  # USD per month
prod_budget_limit         = 50  # USD per month

# GitLab remote state to access upstream modules
gitlab_url        = "https://gitlab.homelab.local"
gitlab_project_id = "123"
gitlab_token      = "glpat-xxxxxxxxxxxx"
```

**Notes:**

- Budget limits are in USD and represent monthly thresholds
- Notifications are sent when actual spending exceeds 100% of the limit
- All three accounts will use the same notification email address

#### Step 7.2: Initialize Terraform with GitLab Backend

Run the initialization script:

```bash
./terraform_init.sh
```

This configures the GitLab HTTP backend with state name `budget`.

#### Step 7.3: Review and Apply the Configuration

```bash
terraform plan
terraform apply
```

This will:

1. Create a monthly budget for the Management account
2. Create a monthly budget for the DEV account (via cross-account role)
3. Create a monthly budget for the PROD account (via cross-account role)
4. Configure email notifications for all budgets
