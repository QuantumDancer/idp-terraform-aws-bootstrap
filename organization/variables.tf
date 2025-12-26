variable "aws_region" {
  description = "Primary AWS region for the organization"
  type        = string
  default     = "eu-central-2"
}

variable "organization_id" {
  description = "ID of the AWS Organization"
  type        = string
}

variable "dev_account_email" {
  description = "Email address for DEV account"
  type        = string
}

variable "prod_account_email" {
  description = "Email address for PROD account"
  type        = string
}
