locals {
  binding_types = { READ_ONLY = "BINDING_TYPE_READ_ONLY", READ_WRITE = "BINDING_TYPE_READ_WRITE" }
  catalog_bindings = { for b in flatten([for p, c in var.products : [for ws, mode in c.bindings : { product = p, workspace_id = ws, mode = mode }]]) :
  "${b.product}/${b.workspace_id}" => b }
}

# ISOLATED securables are bound to the creating workspace automatically; these add other workspaces
# (static IDs from YAML), e.g. read-only access to prod data from an analytics workspace.
resource "databricks_workspace_binding" "catalogs" {
  for_each       = local.catalog_bindings
  securable_type = "catalog"
  securable_name = databricks_catalog.product[each.value.product].name
  workspace_id   = tonumber(each.value.workspace_id)
  binding_type   = local.binding_types[each.value.mode]
}

# Storage credential and external location support READ_WRITE bindings only.
resource "databricks_workspace_binding" "storage_credential" {
  for_each       = toset(var.lake_bindings)
  securable_type = "storage_credential"
  securable_name = databricks_storage_credential.lake.name
  workspace_id   = tonumber(each.key)
  binding_type   = "BINDING_TYPE_READ_WRITE"
}

resource "databricks_workspace_binding" "external_location" {
  for_each       = toset(var.lake_bindings)
  securable_type = "external_location"
  securable_name = databricks_external_location.lake.name
  workspace_id   = tonumber(each.key)
  binding_type   = "BINDING_TYPE_READ_WRITE"
}
