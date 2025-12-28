# ============================================================================
# CloudWatch Logs for CloudTrail
# ============================================================================

# CloudWatch Logs log group for CloudTrail
# trivy:ignore:AVD-AWS-0017 - Cost optimization: Using AWS-managed encryption instead of customer-managed KMS key saves ~$1/month. Logs are still encrypted at rest by default.
resource "aws_cloudwatch_log_group" "cloudtrail" {
  name              = "/aws/cloudtrail/${var.trail_name}"
  retention_in_days = 90 # Match S3 retention for consistency

  tags = {
    Name = "${var.trail_name}-logs"
  }
}

# ============================================================================
# IAM Role for CloudTrail to write to CloudWatch Logs
# ============================================================================

# IAM role that CloudTrail assumes to write to CloudWatch Logs
resource "aws_iam_role" "cloudtrail_cloudwatch" {
  name               = "CloudTrailCloudWatchLogsRole"
  assume_role_policy = data.aws_iam_policy_document.cloudtrail_assume_role.json

  tags = {
    Name = "CloudTrail CloudWatch Logs Role"
  }
}

# Trust policy allowing CloudTrail service to assume the role
data "aws_iam_policy_document" "cloudtrail_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

# ============================================================================
# IAM Policy for CloudWatch Logs write permissions
# ============================================================================

# Policy defining CloudWatch Logs permissions
resource "aws_iam_role_policy" "cloudtrail_cloudwatch" {
  name   = "CloudTrailCloudWatchLogsPolicy"
  role   = aws_iam_role.cloudtrail_cloudwatch.id
  policy = data.aws_iam_policy_document.cloudtrail_cloudwatch_logs.json
}

# Policy document with permissions to create log streams and put log events
data "aws_iam_policy_document" "cloudtrail_cloudwatch_logs" {
  statement {
    sid    = "CreateLogStream"
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]

    resources = [
      "${aws_cloudwatch_log_group.cloudtrail.arn}:*"
    ]
  }
}
