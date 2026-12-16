# Shares with whole schemas and/or tables (objects must exist: run after the producing bundles).
resource "databricks_share" "this" {
  for_each = var.shares
  name     = each.key
  comment  = each.value.comment

  dynamic "object" {
    for_each = toset(each.value.schemas)
    content {
      name             = object.value
      data_object_type = "SCHEMA"
    }
  }

  dynamic "object" {
    for_each = toset(each.value.tables)
    content {
      name             = object.value
      data_object_type = "TABLE"
    }
  }
}

resource "databricks_grant" "recipients" {
  for_each   = { for g in flatten([for s, v in var.shares : [for r in v.recipients : { share = s, recipient = r }]]) : "${g.share}/${g.recipient}" => g }
  share      = databricks_share.this[each.value.share].name
  principal  = databricks_recipient.this[each.value.recipient].name
  privileges = ["SELECT"]
}
