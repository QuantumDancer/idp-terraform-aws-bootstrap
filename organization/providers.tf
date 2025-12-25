provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "organization"
      Environment = "management"
      Project     = "idp-landing-zone"
    }
  }
}
