# Personal access tokens are off by default (OIDC everywhere). When enabled, this ACL is AUTHORITATIVE
# for the workspace (one resource per workspace) and the API requires at least one existing PAT.
resource "databricks_permissions" "tokens" {
  count         = length(var.token_users) > 0 ? 1 : 0
  authorization = "tokens"

  dynamic "access_control" {
    for_each = toset(var.token_users)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }
  depends_on = [databricks_workspace_conf.this]
}

# AWS: password sign-in / API access for admins and API users (authoritative).
resource "databricks_permissions" "passwords" {
  count         = var.password_users == null ? 0 : 1
  authorization = "passwords"

  dynamic "access_control" {
    for_each = toset(var.password_users)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }
}
