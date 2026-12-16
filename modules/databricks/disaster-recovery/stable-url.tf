# Region-independent URL that follows the failover group's primary (account-level URL + stable connection
# ID). Clients, CI (DAB / Terraform host + stable workspace ID) and JDBC/ODBC use it with account-level OAuth.
resource "databricks_disaster_recovery_stable_url" "this" {
  count                = var.stable_url ? 1 : 0
  parent               = "accounts/${var.account_id}"
  stable_url_id        = var.name
  initial_workspace_id = tostring(var.primary.workspace_id)
}
