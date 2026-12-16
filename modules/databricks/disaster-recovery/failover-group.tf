# Managed disaster recovery (gated feature; Mission Critical add-on on both workspaces). One workspace set:
# the primary and the secondary workspace. Unity Catalog replication copies the listed catalogs (metadata
# + managed table data); the whole primary lake maps to a dedicated prefix of the secondary lake, which
# the secondary environment's lake external location covers.
locals {
  location_mappings = [{
    name = "lake"
    uri_by_region = [
      { region = var.primary.region, uri = "${var.primary.lake_url}*" },
      { region = var.secondary.region, uri = "${var.secondary.lake_url}${var.replica_prefix}*" },
    ]
  }]
}

resource "databricks_disaster_recovery_failover_group" "this" {
  parent                 = "accounts/${var.account_id}"
  failover_group_id      = var.name
  initial_primary_region = var.primary.region
  regions                = [var.primary.region, var.secondary.region]

  workspace_sets = [{
    name                       = var.workspace_set
    workspace_ids              = [tostring(var.primary.workspace_id), tostring(var.secondary.workspace_id)]
    replicate_workspace_assets = var.replicate_workspace_assets
    stable_url_names           = var.stable_url ? [databricks_disaster_recovery_stable_url.this[0].name] : null
  }]

  unity_catalog_assets = length(var.catalogs) == 0 ? null : {
    catalogs                       = [for c in var.catalogs : { name = c }]
    data_replication_workspace_set = var.workspace_set
    location_mappings              = local.location_mappings
  }
}
