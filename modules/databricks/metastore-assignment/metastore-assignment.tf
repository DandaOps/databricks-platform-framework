resource "databricks_metastore_assignment" "this" {
  provider     = databricks.account
  workspace_id = var.workspace_id
  metastore_id = var.metastore_id
}

# deployer-<env>: admin of this workspace only.
resource "databricks_mws_permission_assignment" "deployer_env" {
  provider     = databricks.account
  workspace_id = var.workspace_id
  principal_id = var.deployer_env_id
  permissions  = ["ADMIN"]
}

# deployer-account: UC grants are workspace-level APIs → USER is enough.
resource "databricks_mws_permission_assignment" "deployer_account" {
  provider     = databricks.account
  workspace_id = var.workspace_id
  principal_id = var.deployer_account_id
  permissions  = ["USER"]
}

# databricks_grant (not databricks_grants): the metastore is shared by all environments and
# databricks_grants is authoritative — one environment would wipe the others' privileges.
locals {
  # Extra metastore privileges for the stage-4 features this environment uses.
  feature_privileges = {
    connections         = ["CREATE_CONNECTION"]
    service_credentials = ["CREATE_SERVICE_CREDENTIAL"]
    sharing             = ["CREATE_SHARE", "CREATE_RECIPIENT"]
    providers           = ["USE_PROVIDER"] # mount Databricks-to-Databricks shares (received_shares); token providers are not used
    allowlist           = ["MANAGE_ALLOWLIST"]
  }
  deployer_env_privileges = distinct(concat(var.deployer_env_privileges, flatten([for f in var.deployer_env_features : local.feature_privileges[f]])))
}

resource "databricks_grant" "deployer_env" {
  provider   = databricks.workspace
  metastore  = var.metastore_id
  principal  = var.deployer_env_application_id
  privileges = local.deployer_env_privileges
  depends_on = [databricks_metastore_assignment.this, databricks_mws_permission_assignment.deployer_account]
}
