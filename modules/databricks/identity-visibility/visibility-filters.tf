# Group visibility for automatic identity management: only IdP groups matching a filter can be found in
# directory search and group pickers, in every workspace. No filter = every group is visible; the first
# filter hides all other groups (also the platform groups — add a filter that matches them).
resource "databricks_account_iam_identity_visibility_filter_v2" "group" {
  for_each                      = var.group_filters
  parent                        = "accounts/${var.account_id}"
  principal_type                = "GROUP"
  identity_visibility_filter_id = each.key
  exact                         = each.value.external_id == null ? null : { external_id = each.value.external_id }
  prefix                        = each.value.prefix == null ? null : { display_name_prefix = each.value.prefix }
  regex                         = each.value.regex == null ? null : { display_name_regex = each.value.regex }
}
