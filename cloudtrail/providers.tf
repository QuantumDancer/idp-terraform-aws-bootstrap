provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "cloudtrail"
      Environment = "management"
      Project     = "idp-landing-zone"
    }
  }
}
