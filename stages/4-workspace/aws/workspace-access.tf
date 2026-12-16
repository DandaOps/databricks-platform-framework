module "workspace_access" {
  source             = "../../../modules/databricks/workspace-access"
  groups             = try(local.security.workspace_access, {})
  service_principals = local.bundles
  entitlements = { for g, e in try(local.security.entitlements, {}) : g => {
    workspace_access           = try(e.workspace_access, null)
    workspace_consume          = try(e.workspace_consume, null)
    databricks_sql_access      = try(e.databricks_sql_access, null)
    allow_cluster_create       = try(e.allow_cluster_create, null)
    allow_instance_pool_create = try(e.allow_instance_pool_create, null)
  } }
  group_ids = local.ids.groups
  # security.yaml bundles_sql_access: products whose bundles SP creates Genie spaces.
  sql_access_service_principals = { for p in try(local.security.bundles_sql_access, []) : p => local.ids.bundles["${p}-${var.environment}"].id }
}

# Workspace catalog (auto-created, named after the workspace): optional lock-down to the listed principals.
module "workspace_catalog" {
  source     = "../../../modules/databricks/workspace-catalog"
  count      = try(local.security.workspace_catalog.lock, false) ? 1 : 0
  name       = coalesce(try(local.security.workspace_catalog.name, null), replace(local.databricks.workspace_name, "-", "_"))
  grants     = try(local.security.workspace_catalog.grants, {})
  depends_on = [module.workspace_access]
}
