variable "aws_region" {
  description = "Primary AWS region for the organization"
  type        = string
  default     = "eu-central-2"
}

variable "organization_id" {
  description = "ID of the AWS Organization"
  type        = string
}
