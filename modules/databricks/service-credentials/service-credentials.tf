# Unity Catalog service credentials (purpose SERVICE): governed access from jobs to cloud services
# (e.g. Key Vault, Event Hubs, Secrets Manager). ISOLATED → usable in this workspace only.
resource "databricks_credential" "this" {
  for_each       = var.credentials
  name           = "svc-${var.prefix}-${each.key}"
  purpose        = "SERVICE"
  isolation_mode = "ISOLATION_MODE_ISOLATED"
  comment        = each.value.comment

  dynamic "azure_managed_identity" {
    for_each = each.value.azure_access_connector_id == null ? [] : [1]
    content {
      access_connector_id = each.value.azure_access_connector_id
      managed_identity_id = each.value.azure_managed_identity_id
    }
  }

  dynamic "aws_iam_role" {
    for_each = each.value.aws_iam_role_arn == null ? [] : [1]
    content {
      role_arn = each.value.aws_iam_role_arn
    }
  }
}

# ACCESS for the bundles service principals of the listed products.
resource "databricks_grant" "access" {
  for_each   = { for g in flatten([for c, v in var.credentials : [for p, app in v.products : { credential = c, product = p, principal = app }]]) : "${g.credential}/${g.product}" => g }
  credential = databricks_credential.this[each.value.credential].name
  principal  = each.value.principal
  privileges = ["ACCESS"]
}
