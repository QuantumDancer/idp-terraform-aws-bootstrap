# Service Control Policies (SCPs) for AWS Organization
#
# This file implements security and cost control policies across the organization:
# - Root-level policies: Apply to all accounts
# - NonProd OU policies: Apply to accounts in the Workloads NonProd OU
# - Prod OU policies: Apply accounts in the Workloads Prod OU
#
# NOTE: Management account is exempt from SCPs (AWS behavior by design)

# ============================================================================
# Root-Level Policies (Applied to All Accounts)
# ============================================================================

# Policy 1: Deny Leaving Organization
# Prevents member accounts from leaving the AWS organization
resource "aws_organizations_policy" "deny_leave_org" {
  name        = "DenyLeaveOrganization"
  description = "Prevent member accounts from leaving the AWS organization"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyLeaveOrganization"
        Effect   = "Deny"
        Action   = "organizations:LeaveOrganization"
        Resource = "*"
      }
    ]
  })

  tags = {
    Name        = "DenyLeaveOrganization"
    ManagedBy   = "Terraform"
    Environment = "organization"
  }
}

# Policy 2: Region Restriction
# Restricts AWS operations to approved regions (home region + us-east-1)
# Uses NotAction to exempt global services (IAM, Organizations, Route53, etc.)
resource "aws_organizations_policy" "region_restriction" {
  name        = "RegionRestriction"
  description = "Restrict AWS operations to approved regions (home region, us-east-1)"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyNonApprovedRegions"
        Effect = "Deny"
        NotAction = [
          # Global services exempt from region restriction
          "iam:*",
          "organizations:*",
          "route53:*",
          "cloudfront:*",
          "support:*",
          "budgets:*",
          "sts:*",
          "account:*",
          "globalaccelerator:*",
          "importexport:*",
          "trustedadvisor:*",
          "shield:*",
          "waf:*"
        ]
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "aws:RequestedRegion" = [
              var.aws_region, # Home region
              "us-east-1"     # Required for some global services
            ]
          }
        }
      }
    ]
  })

  tags = {
    Name        = "RegionRestriction"
    ManagedBy   = "Terraform"
    Environment = "organization"
  }
}

# Policy 3: Deny Root User Actions
# Blocks direct root user login to member accounts
# Exception: Allows AssumeRoot/RootSession via IAM Identity Center
# Uses aws:AssumedRoot condition key to differentiate between:
#   - Direct root login (aws:AssumedRoot is null) → DENIED
#   - AssumeRoot session (aws:AssumedRoot exists) → ALLOWED
# Reference: https://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRoot.html
resource "aws_organizations_policy" "deny_root_user" {
  name        = "DenyRootUserActions"
  description = "Block direct root user login (allows AssumeRoot/RootSession via IAM Identity Center)"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyDirectRootUserAccess"
        Effect   = "Deny"
        Action   = "*"
        Resource = "*"
        Condition = {
          ArnLike = {
            # Match root user ARN
            "aws:PrincipalArn" = ["arn:aws:iam::*:root"]
          }
          # Deny when aws:AssumedRoot is null (i.e., NOT an AssumeRoot session)
          # This blocks direct root login but allows RootSession
          Null = {
            "aws:AssumedRoot" = "true"
          }
        }
      }
    ]
  })

  tags = {
    Name        = "DenyRootUserActions"
    ManagedBy   = "Terraform"
    Environment = "organization"
  }
}

# Policy 4: Deny Disabling CloudTrail
# Protects organization trail from deletion or modification
resource "aws_organizations_policy" "deny_disable_cloudtrail" {
  name        = "DenyDisableCloudTrail"
  description = "Protect organization trail from deletion or modification"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ProtectCloudTrail"
        Effect = "Deny"
        Action = [
          "cloudtrail:StopLogging",
          "cloudtrail:DeleteTrail",
          "cloudtrail:UpdateTrail",
          "cloudtrail:PutEventSelectors"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name        = "DenyDisableCloudTrail"
    ManagedBy   = "Terraform"
    Environment = "organization"
  }
}

# ============================================================================
# NonProd OU Policies (Applied to DEV Account)
# ============================================================================

# Policy 5: NonProd Instance Restrictions
# Restricts EC2 instance types to t3.micro, t3.small, t3.medium for cost control
resource "aws_organizations_policy" "nonprod_instance_restrictions" {
  name        = "NonProdInstanceRestrictions"
  description = "Restrict EC2 instance types to t3.micro/small/medium in non-production environments"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyExpensiveInstanceTypes"
        Effect = "Deny"
        Action = "ec2:RunInstances"
        Resource = [
          "arn:aws:ec2:*:*:instance/*"
        ]
        Condition = {
          StringNotLike = {
            "ec2:InstanceType" = [
              "t3.micro",
              "t3.small",
              "t3.medium"
            ]
          }
        }
      }
    ]
  })

  tags = {
    Name        = "NonProdInstanceRestrictions"
    ManagedBy   = "Terraform"
    Environment = "nonprod"
  }
}

# ============================================================================
# Prod OU Policies (Applied to PROD Account)
# ============================================================================

# Policy 6: Prod Require Encryption
# Enforces encryption at rest for EBS, RDS, and S3 in production
resource "aws_organizations_policy" "prod_require_encryption" {
  name        = "ProdRequireEncryption"
  description = "Enforce encryption at rest for EBS, RDS, and S3 in production"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # EBS Volume Encryption
      {
        Sid    = "DenyUnencryptedEBSVolumes"
        Effect = "Deny"
        Action = "ec2:RunInstances"
        Resource = [
          "arn:aws:ec2:*:*:volume/*"
        ]
        Condition = {
          Bool = {
            "ec2:Encrypted" = "false"
          }
        }
      },
      # RDS Encryption
      {
        Sid    = "DenyUnencryptedRDS"
        Effect = "Deny"
        Action = [
          "rds:CreateDBInstance",
          "rds:CreateDBCluster"
        ]
        Resource = "*"
        Condition = {
          Bool = {
            "rds:StorageEncrypted" = "false"
          }
        }
      },
      # S3 Bucket Encryption
      {
        Sid      = "DenyUnencryptedS3Buckets"
        Effect   = "Deny"
        Action   = "s3:CreateBucket"
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "s3:x-amz-server-side-encryption" = [
              "AES256",
              "aws:kms"
            ]
          }
        }
      }
    ]
  })

  tags = {
    Name        = "ProdRequireEncryption"
    ManagedBy   = "Terraform"
    Environment = "prod"
  }
}

# Policy 7: Prod Require IMDSv2
# Requires EC2 instances to use IMDSv2 (not vulnerable IMDSv1)
resource "aws_organizations_policy" "prod_require_imdsv2" {
  name        = "ProdRequireIMDSv2"
  description = "Require EC2 instances to use IMDSv2 (not vulnerable IMDSv1) in production"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyIMDSv1"
        Effect = "Deny"
        Action = "ec2:RunInstances"
        Resource = [
          "arn:aws:ec2:*:*:instance/*"
        ]
        Condition = {
          StringNotEquals = {
            "ec2:MetadataHttpTokens" = "required"
          }
        }
      }
    ]
  })

  tags = {
    Name        = "ProdRequireIMDSv2"
    ManagedBy   = "Terraform"
    Environment = "prod"
  }
}

# Policy 8: Prod Prevent Public S3
# Blocks public S3 bucket creation and public ACLs in production
resource "aws_organizations_policy" "prod_prevent_public_s3" {
  name        = "ProdPreventPublicS3"
  description = "Block public S3 bucket creation and public ACLs in production"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # Deny disabling S3 Block Public Access
      {
        Sid    = "DenyDisablingS3BlockPublicAccess"
        Effect = "Deny"
        Action = [
          "s3:PutAccountPublicAccessBlock"
        ]
        Resource = "*"
        Condition = {
          Bool = {
            "s3:BlockPublicAcls"       = "false"
            "s3:BlockPublicPolicy"     = "false"
            "s3:IgnorePublicAcls"      = "false"
            "s3:RestrictPublicBuckets" = "false"
          }
        }
      },
      # Deny public ACLs
      {
        Sid    = "DenyPublicACLs"
        Effect = "Deny"
        Action = [
          "s3:PutObjectAcl",
          "s3:PutBucketAcl"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = [
              "public-read",
              "public-read-write",
              "authenticated-read"
            ]
          }
        }
      }
    ]
  })

  tags = {
    Name        = "ProdPreventPublicS3"
    ManagedBy   = "Terraform"
    Environment = "prod"
  }
}

# ============================================================================
# Policy Attachments
# ============================================================================

# Root-Level Policy Attachments (Apply to all accounts)

resource "aws_organizations_policy_attachment" "deny_leave_org_root" {
  policy_id = aws_organizations_policy.deny_leave_org.id
  target_id = aws_organizations_organization.this.roots[0].id
}

resource "aws_organizations_policy_attachment" "region_restriction_root" {
  policy_id = aws_organizations_policy.region_restriction.id
  target_id = aws_organizations_organization.this.roots[0].id
}

resource "aws_organizations_policy_attachment" "deny_root_user_root" {
  policy_id = aws_organizations_policy.deny_root_user.id
  target_id = aws_organizations_organization.this.roots[0].id
}

resource "aws_organizations_policy_attachment" "deny_disable_cloudtrail_root" {
  policy_id = aws_organizations_policy.deny_disable_cloudtrail.id
  target_id = aws_organizations_organization.this.roots[0].id
}

# NonProd OU Policy Attachment (Apply to DEV account)

resource "aws_organizations_policy_attachment" "nonprod_instance_restrictions" {
  policy_id = aws_organizations_policy.nonprod_instance_restrictions.id
  target_id = aws_organizations_organizational_unit.workloads_nonprod.id
}

# Prod OU Policy Attachments (Apply to PROD account)

resource "aws_organizations_policy_attachment" "prod_require_encryption" {
  policy_id = aws_organizations_policy.prod_require_encryption.id
  target_id = aws_organizations_organizational_unit.workloads_prod.id
}

resource "aws_organizations_policy_attachment" "prod_require_imdsv2" {
  policy_id = aws_organizations_policy.prod_require_imdsv2.id
  target_id = aws_organizations_organizational_unit.workloads_prod.id
}

resource "aws_organizations_policy_attachment" "prod_prevent_public_s3" {
  policy_id = aws_organizations_policy.prod_prevent_public_s3.id
  target_id = aws_organizations_organizational_unit.workloads_prod.id
}
