# Data Classification per product catalog (serverless; results in system.data_classification.results).
# Needs ownership or USE_CATALOG + MANAGE on the catalog: deployer-<env> owns it (or is in the owner group).
resource "databricks_data_classification_catalog_config" "this" {
  for_each         = { for p, c in var.products : p => c.data_classification if c.data_classification != null }
  parent           = "catalogs/${var.catalogs[each.key]}"
  included_schemas = length(each.value.included_schemas) > 0 ? { names = each.value.included_schemas } : null
  excluded_schemas = length(each.value.excluded_schemas) > 0 ? { names = each.value.excluded_schemas } : null
  # Public Preview: per-class override of the metastore auto-tagging setting.
  auto_tag_configs = length(each.value.auto_tagging) > 0 ? [for tag, on in each.value.auto_tagging : {
    classification_tag = tag
    auto_tagging_mode  = on ? "AUTO_TAGGING_ENABLED" : "AUTO_TAGGING_DISABLED"
  }] : null
}
