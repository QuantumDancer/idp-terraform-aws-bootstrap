# ============================================================================
# Management Account Budget
# ============================================================================

resource "aws_budgets_budget" "management" {
  name              = "idp-management-monthly"
  budget_type       = "COST"
  limit_amount      = var.management_budget_limit
  limit_unit        = "USD"
  time_unit         = "MONTHLY"
  time_period_start = "2025-12-01_00:00"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_notification_email]
  }

  tags = {
    Name = "idp-management-monthly"
  }
}


# ============================================================================
# DEV Account Budget
# ============================================================================

resource "aws_budgets_budget" "dev" {
  provider = aws.dev

  name              = "idp-dev-monthly"
  budget_type       = "COST"
  limit_amount      = var.dev_budget_limit
  limit_unit        = "USD"
  time_unit         = "MONTHLY"
  time_period_start = "2025-12-01_00:00"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_notification_email]
  }

  tags = {
    Name = "idp-dev-monthly"
  }
}

# ============================================================================
# PROD Account Budget
# ============================================================================

resource "aws_budgets_budget" "prod" {
  provider = aws.prod

  name              = "idp-prod-monthly"
  budget_type       = "COST"
  limit_amount      = var.prod_budget_limit
  limit_unit        = "USD"
  time_unit         = "MONTHLY"
  time_period_start = "2025-12-01_00:00"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_notification_email]
  }

  tags = {
    Name = "idp-prod-monthly"
  }
}
