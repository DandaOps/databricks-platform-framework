# One metastore per region (Databricks limit). Managed storage is set per catalog.
resource "databricks_metastore" "this" {
  for_each      = var.metastores
  name          = each.key
  region        = each.value.region
  owner         = var.owner_group
  force_destroy = false

  # Delta Sharing (null = unchanged). INTERNAL_AND_EXTERNAL also allows open sharing (token recipients).
  delta_sharing_scope                               = try(each.value.delta_sharing.scope, null)
  delta_sharing_recipient_token_lifetime_in_seconds = try(each.value.delta_sharing.token_lifetime_seconds, null)
  delta_sharing_organization_name                   = try(each.value.delta_sharing.organization_name, null)
}
