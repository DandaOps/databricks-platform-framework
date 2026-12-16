# Governed tags (account-wide): only the listed values can be assigned to the key.
resource "databricks_tag_policy" "this" {
  for_each    = var.tag_policies
  tag_key     = each.key
  description = each.value.description
  values      = length(each.value.values) > 0 ? [for v in each.value.values : { name = v }] : null
}
