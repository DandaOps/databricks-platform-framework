output "shares" {
  value = keys(databricks_share.this)
}
output "recipients" {
  value = keys(databricks_recipient.this)
}
