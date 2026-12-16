locals {
  foreign_catalogs = { for f in flatten([for c, v in var.connections : [for k, fc in v.foreign_catalogs : merge(fc, { connection = c, key = k })]]) : f.key => f }

  foreign_readers = { for g in flatten([for k, f in local.foreign_catalogs : concat(
    [for grp in f.reader_groups : { catalog = k, id = "group:${grp}", principal = grp }],
    [for p, app in f.products : { catalog = k, id = "product:${p}", principal = app }],
  )]) : "${g.catalog}/${g.id}" => g }
}

# Foreign catalog <env>_<name>, ISOLATED to this workspace like the product catalogs.
resource "databricks_catalog" "foreign" {
  for_each        = local.foreign_catalogs
  name            = "${var.environment}_${each.key}"
  connection_name = databricks_connection.this[each.value.connection].name
  options         = each.value.options
  isolation_mode  = "ISOLATED"
  comment         = "Foreign catalog ${each.key} (${var.environment})"
}

# Read-only access for reader groups and the bundles service principals of the listed products.
resource "databricks_grant" "foreign_readers" {
  for_each   = local.foreign_readers
  catalog    = databricks_catalog.foreign[each.value.catalog].name
  principal  = each.value.principal
  privileges = ["USE_CATALOG", "USE_SCHEMA", "SELECT"]
}
