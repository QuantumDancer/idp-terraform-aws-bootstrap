# IAM Identity Center is a regional service - all resources must use the region where it was enabled
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "iam-identity-center"
      Environment = "management"
      Project     = "idp-landing-zone"
    }
  }
}
