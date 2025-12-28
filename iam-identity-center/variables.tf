variable "aws_region" {
  description = "AWS region where IAM Identity Center is enabled"
  type        = string
  default     = "eu-central-1"
}

variable "management_account_id" {
  description = "AWS Account ID of the Management account"
  type        = string
}

variable "gitlab_url" {
  description = "GitLab instance URL for remote state backend"
  type        = string
  sensitive   = true
}

variable "gitlab_project_id" {
  description = "GitLab project ID for remote state backend"
  type        = string
}

variable "gitlab_token" {
  description = "GitLab access token for remote state backend"
  type        = string
  sensitive   = true
}
