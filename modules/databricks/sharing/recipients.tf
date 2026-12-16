# Databricks-to-Databricks recipients: identified by the recipient metastore's sharing identifier
# (<cloud>:<region>:<metastore-uuid>), no tokens.
resource "databricks_recipient" "this" {
  for_each                           = var.recipients
  name                               = each.key
  authentication_type                = "DATABRICKS"
  data_recipient_global_metastore_id = each.value.sharing_identifier
  comment                            = each.value.comment
}
