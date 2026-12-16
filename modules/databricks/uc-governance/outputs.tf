output "tag_assignments" {
  value = keys(databricks_entity_tag_assignment.this)
}
output "data_classification" {
  value = { for k, c in databricks_data_classification_catalog_config.this : k => c.parent }
}
output "monitored_schemas" {
  value = keys(databricks_data_quality_monitor.schema)
}
output "policies" {
  value = { for k, p in databricks_policy_info.this : k => "${p.policy_type} ${p.on_securable_type}:${p.on_securable_fullname}" }
}
output "access_requests" {
  value = keys(databricks_rfa_access_request_destinations.catalog)
}
