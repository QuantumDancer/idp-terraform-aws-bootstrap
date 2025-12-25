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

#### Step 1.2: Configure AWS CLI with Root Credentials

**IMPORTANT**: We'll use direct access to the root account only for the CloudFormation bootstrap.

```bash
# Configure AWS CLI
aws login
# AWS Region [us-east-1]: us-east-1
# In the browser, log in to your AWS account with the root account

# Test credentials
aws sts get-caller-identity
```

Expected output:

```json
{
  "UserId": "123456789012",
  "Account": "123456789012",
  "Arn": "arn:aws:iam::123456789012:root"
}
```

### Step 1.3: Note Your Account ID

```bash
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo "Management Account ID: $AWS_ACCOUNT_ID"
```

### Phase 2: CloudFormation Bootstrap

#### Step 2.1: Deploy TerraformExecutionRole Role

```bash
cd bootstrap/

# Deploy CloudFormation stack
aws cloudformation create-stack \
  --stack-name terraform-bootstrap \
  --template-body file://TerraformExecutionRole.yaml \
  --parameters ParameterKey=AccountId,ParameterValue=$AWS_ACCOUNT_ID \
  --capabilities CAPABILITY_NAMED_IAM

# Wait for stack creation (takes ~2 minutes)
aws cloudformation wait stack-create-complete \
  --stack-name terraform-bootstrap

# Verify stack creation
aws cloudformation describe-stacks \
  --stack-name terraform-bootstrap \
  --query 'Stacks[0].StackStatus' \
  --output text
```

Expected output: `CREATE_COMPLETE`
