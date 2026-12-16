locals {
  system_schema_grants = { for g in flatten([for grp, schemas in var.system_schema_grants : [for s in schemas : { group = grp, schema = s }]]) : "${g.group}/${g.schema}" => g }
}

# Most system schemas are enabled automatically and must not be declared (provider docs);
# list here only schemas that `databricks system-schemas list` reports as not enabled.
resource "databricks_system_schema" "this" {
  for_each = toset(var.enable_system_schemas)
  schema   = each.key
}

# databricks_grant (additive): the system catalog is metastore-wide.
resource "databricks_grant" "system_catalog" {
  for_each   = var.system_schema_grants
  catalog    = "system"
  principal  = each.key
  privileges = ["USE_CATALOG"]
}

resource "databricks_grant" "system_schemas" {
  for_each   = local.system_schema_grants
  schema     = "system.${each.value.schema}"
  principal  = each.value.group
  privileges = ["USE_SCHEMA", "SELECT"]
  depends_on = [databricks_system_schema.this]
}
