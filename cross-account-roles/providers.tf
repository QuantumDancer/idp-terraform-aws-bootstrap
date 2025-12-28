provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "cross-account-roles"
      Environment = "management"
      Project     = "idp-landing-zone"
    }
  }
}
