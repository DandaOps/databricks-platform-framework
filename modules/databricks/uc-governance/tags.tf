locals {
  tag_assignments = merge(
    { for t in flatten([for p, c in var.products : [for k, v in merge(var.catalog_tags, c.tags) : {
      product = p, entity_type = "catalogs", entity = var.catalogs[p], key = k, value = v
    }]]) : "${t.product}/catalog/${t.key}" => t },
    { for t in flatten([for p, c in var.products : [for k, v in c.landing_tags : {
      product = p, entity_type = "schemas", entity = var.landing_schemas[p], key = k, value = v
    }]]) : "${t.product}/landing/${t.key}" => t },
  )
}

# Tags on the catalogs and landing schemas the platform creates (schemas, tables and volumes of the
# products are tagged by the products). Governed tags need roles/tagPolicy.assigner for deployer-<env>.
resource "databricks_entity_tag_assignment" "this" {
  for_each    = local.tag_assignments
  entity_type = each.value.entity_type
  entity_name = each.value.entity
  tag_key     = each.value.key
  tag_value   = each.value.value
}
