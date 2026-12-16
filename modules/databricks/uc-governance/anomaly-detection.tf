locals {
  monitored_schemas = { for m in flatten([for p, c in var.products : [for s, cfg in c.anomaly_detection : merge(cfg, { product = p, schema = s })]]) :
  "${m.product}/${m.schema}" => m }
}

# Schemas are created by the products (DAB): look them up by the contract name <env>_<product>.<schema>
# (no dependency on the catalog resource, so the monitor's object_id stays known in every plan).
data "databricks_schema" "monitored" {
  for_each = local.monitored_schemas
  name     = "${var.environment}_${each.value.product}.${each.value.schema}"
}

# Schema-level anomaly detection (freshness/completeness, serverless). Table-level profiling belongs to
# the products (DAB quality_monitors). Needs MANAGE on the schema or catalog: deployer-<env> owns the catalog.
resource "databricks_data_quality_monitor" "schema" {
  for_each    = local.monitored_schemas
  object_type = "schema"
  # schema_info is always returned by the API; the id fallback only serves mock-provider tests (no blocks).
  object_id = try(data.databricks_schema.monitored[each.key].schema_info[0].schema_id, data.databricks_schema.monitored[each.key].id)
  anomaly_detection_config = {
    excluded_table_full_names = length(each.value.excluded_tables) > 0 ? [
      for t in each.value.excluded_tables : "${var.environment}_${each.value.product}.${each.value.schema}.${t}"
    ] : null
    # Without destinations no alert (an empty block would delete the alert and fail the apply).
    notification_settings = length(each.value.destination_ids) > 0 ? {
      on_unhealthy_table = { destination_ids = each.value.destination_ids }
    } : null
  }
}
