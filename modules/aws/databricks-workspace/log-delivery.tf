# Optional audit log delivery for this workspace.
resource "databricks_mws_credentials" "log_delivery" {
  count            = var.log_delivery == null ? 0 : 1
  credentials_name = "${var.workspace_name}-log-delivery"
  role_arn         = var.log_delivery.role_arn
}

resource "databricks_mws_storage_configurations" "log_delivery" {
  count                      = var.log_delivery == null ? 0 : 1
  account_id                 = var.databricks_account_id
  storage_configuration_name = "${var.workspace_name}-log-delivery"
  bucket_name                = var.log_delivery.bucket
}

resource "databricks_mws_log_delivery" "audit" {
  count                    = var.log_delivery == null ? 0 : 1
  account_id               = var.databricks_account_id
  credentials_id           = databricks_mws_credentials.log_delivery[0].credentials_id
  storage_configuration_id = databricks_mws_storage_configurations.log_delivery[0].storage_configuration_id
  config_name              = "${var.workspace_name}-audit"
  log_type                 = "AUDIT_LOGS"
  output_format            = "JSON"
  delivery_path_prefix     = "audit/${var.workspace_name}"
  workspace_ids_filter     = [databricks_mws_workspaces.this.workspace_id]
}
