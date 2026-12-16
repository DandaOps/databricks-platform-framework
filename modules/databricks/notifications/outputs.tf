output "ids" {
  value = { for k, d in databricks_notification_destination.this : k => d.id }
}
