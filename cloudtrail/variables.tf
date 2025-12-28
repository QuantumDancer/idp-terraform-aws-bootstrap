variable "aws_region" {
  description = "Primary AWS region for CloudTrail"
  type        = string
  default     = "eu-central-1"
}

variable "management_account_id" {
  description = "AWS Management Account ID"
  type        = string
}

variable "trail_name" {
  description = "Name of the CloudTrail trail"
  type        = string
  default     = "idp-organization-trail"
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket for CloudTrail logs"
  type        = string
  default     = "idp-cloudtrail-logs"
}

variable "log_retention_days" {
  description = "Number of days to retain CloudTrail logs in S3"
  type        = number
  default     = 90
}
