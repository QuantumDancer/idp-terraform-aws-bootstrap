# ============================================================================
# Remote state to get account IDs from organization module
# ============================================================================

data "terraform_remote_state" "organization" {
  backend = "http"

  config = {
    address  = "${var.gitlab_url}/api/v4/projects/${var.gitlab_project_id}/terraform/state/organization"
    username = "terraform"
    password = var.gitlab_token
  }
}
