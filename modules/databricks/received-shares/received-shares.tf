locals {
  readers = { for g in flatten([for k, c in var.catalogs : concat(
    [for grp in c.reader_groups : { catalog = k, id = "group:${grp}", principal = grp }],
    [for p, app in c.products : { catalog = k, id = "product:${p}", principal = app }],
  )]) : "${g.catalog}/${g.id}" => g }
}

# Databricks-to-Databricks recipient side: the provider object appears automatically once the provider
# shares with this metastore's sharing identifier (no token, no credential file). Mounting a share needs
# CREATE_CATALOG + USE_PROVIDER on the metastore (deployer_features: [providers]).
resource "databricks_catalog" "shared" {
  for_each       = var.catalogs
  name           = "${var.environment}_${each.key}"
  provider_name  = each.value.provider
  share_name     = each.value.share
  isolation_mode = "ISOLATED"
  comment        = coalesce(each.value.comment, "Delta Sharing catalog ${each.value.provider}.${each.value.share} (${var.environment})")
}

# Shared data is read-only.
resource "databricks_grant" "readers" {
  for_each   = local.readers
  catalog    = databricks_catalog.shared[each.value.catalog].name
  principal  = each.value.principal
  privileges = ["USE_CATALOG", "USE_SCHEMA", "SELECT"]
}
