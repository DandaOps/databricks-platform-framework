# Assigning a governed tag needs roles/tagPolicy.assigner on its tag policy (account admins have it):
# deployer-<env> tags the catalogs it creates (stage 4), stewards tag data in the products.
resource "databricks_access_control_rule_set" "tag_policy" {
  for_each = var.tag_policies
  name     = "accounts/${var.account_id}/tagPolicies/${each.value.id}/ruleSets/default"

  grant_rules {
    principals = each.value.assigners
    role       = "roles/tagPolicy.assigner"
  }
  dynamic "grant_rules" {
    for_each = length(each.value.managers) > 0 ? [1] : []
    content {
      principals = each.value.managers
      role       = "roles/tagPolicy.manager"
    }
  }
}
