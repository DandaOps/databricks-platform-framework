resource "databricks_permission_assignment" "groups" {
  for_each    = var.groups
  group_name  = each.key
  permissions = [each.value]
}

resource "databricks_permission_assignment" "service_principals" {
  for_each               = var.service_principals
  service_principal_name = each.value
  permissions            = ["USER"]
}

# Entitlements per assigned account group (e.g. consumers: workspace_consume only). Authoritative for
# that group's entitlements: unspecified ones are removed (sent as unset: consume conflicts with the others).
resource "databricks_entitlements" "groups" {
  for_each                   = var.entitlements
  group_id                   = var.group_ids[each.key]
  workspace_access           = each.value.workspace_access ? true : null
  workspace_consume          = each.value.workspace_consume ? true : null
  databricks_sql_access      = each.value.databricks_sql_access ? true : null
  allow_cluster_create       = each.value.allow_cluster_create ? true : null
  allow_instance_pool_create = each.value.allow_instance_pool_create ? true : null
  depends_on                 = [databricks_permission_assignment.groups]
}

# Databricks SQL entitlement for bundles service principals that create Genie spaces (consumer access
# is not enough). Manages direct entitlements only; inherited ones (users group) stay.
resource "databricks_entitlements" "service_principals" {
  for_each              = var.sql_access_service_principals
  service_principal_id  = each.value
  databricks_sql_access = true
  depends_on            = [databricks_permission_assignment.service_principals]
}
