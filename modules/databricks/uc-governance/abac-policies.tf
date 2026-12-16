locals {
  policies = { for x in flatten([for p, c in var.products : [for name, pol in c.policies : merge(pol, { product = p, name = name })]]) :
  "${x.product}/${x.name}" => x }
}

# ABAC row filter / column mask policies on product catalogs or schemas, conditions on governed tags.
# The functions are referenced, not created. Needs MANAGE (or ownership) on the securable and EXECUTE on
# the function for deployer-<env>. Readers need serverless or DBR 16.4+ compute.
resource "databricks_policy_info" "this" {
  for_each              = local.policies
  name                  = each.value.name
  on_securable_type     = each.value.schema == null ? "CATALOG" : "SCHEMA"
  on_securable_fullname = each.value.schema == null ? var.catalogs[each.value.product] : "${var.catalogs[each.value.product]}.${each.value.schema}"
  policy_type           = "POLICY_TYPE_${each.value.type}"
  for_securable_type    = "TABLE"
  to_principals         = each.value.to
  except_principals     = length(each.value.except) > 0 ? each.value.except : null
  when_condition        = each.value.when
  match_columns         = length(each.value.match_columns) > 0 ? each.value.match_columns : null
  comment               = each.value.comment

  row_filter = each.value.type == "ROW_FILTER" ? {
    function_name = each.value.function
    using         = length(each.value.using) > 0 ? each.value.using : null
  } : null
  column_mask = each.value.type == "COLUMN_MASK" ? {
    function_name = each.value.function
    on_column     = each.value.on_column
    using         = length(each.value.using) > 0 ? each.value.using : null
  } : null
}
