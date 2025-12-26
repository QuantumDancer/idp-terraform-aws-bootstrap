variable "aws_region" {
  description = "Primary AWS region for the organization"
  type        = string
  default     = "eu-central-1"
}

variable "budget_notification_email" {
  description = "Email address for budget notifications"
  type        = string
}

variable "management_budget_limit" {
  description = "Monthly budget limit for Management account (USD)"
  type        = number
  default     = 10
}

variable "dev_budget_limit" {
  description = "Monthly budget limit for DEV account (USD)"
  type        = number
  default     = 20
}

variable "prod_budget_limit" {
  description = "Monthly budget limit for PROD account (USD)"
  type        = number
  default     = 50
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
