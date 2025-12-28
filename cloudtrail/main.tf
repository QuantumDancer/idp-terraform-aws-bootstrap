# ============================================================================
# CloudTrail Organization Trail
# ============================================================================

# trivy:ignore:AVD-AWS-0015 - Cost optimization: Using AWS-managed encryption instead of customer-managed KMS key saves ~$1/month. Data is still encrypted at rest with AES256.
resource "aws_cloudtrail" "organization" {
  name                          = var.trail_name
  s3_bucket_name                = aws_s3_bucket.cloudtrail.id
  include_global_service_events = true
  is_multi_region_trail         = true
  is_organization_trail         = true
  enable_log_file_validation    = true

  # CloudWatch Logs integration for real-time log analysis
  cloud_watch_logs_group_arn = "${aws_cloudwatch_log_group.cloudtrail.arn}:*"
  cloud_watch_logs_role_arn  = aws_iam_role.cloudtrail_cloudwatch.arn

  # Advanced event selectors for better cost control
  # Only log management events, no data events
  advanced_event_selector {
    name = "Log all management events"

    field_selector {
      field  = "eventCategory"
      equals = ["Management"]
    }
  }

  depends_on = [
    aws_s3_bucket_policy.cloudtrail,
    aws_s3_bucket.cloudtrail,
    aws_iam_role_policy.cloudtrail_cloudwatch
  ]
}
