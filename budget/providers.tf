provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "budget"
      Environment = "management"
      Project     = "idp-landing-zone"
    }
  }
}

# Provider for DEV account - assumes TerraformExecutionRole
# Works both locally (with management account credentials) and in CI/CD
provider "aws" {
  alias  = "dev"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${data.terraform_remote_state.organization.outputs.dev_account_id}:role/TerraformExecutionRole"
  }

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "budget"
      Environment = "dev"
      Project     = "idp-landing-zone"
    }
  }
}

# Provider for PROD account - assumes TerraformExecutionRole
# Works both locally (with management account credentials) and in CI/CD
provider "aws" {
  alias  = "prod"
  region = var.aws_region

  assume_role {
    role_arn = "arn:aws:iam::${data.terraform_remote_state.organization.outputs.prod_account_id}:role/TerraformExecutionRole"
  }

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "budget"
      Environment = "prod"
      Project     = "idp-landing-zone"
    }
  }
}
