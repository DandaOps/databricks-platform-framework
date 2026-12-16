output "groups" {
  value = keys(databricks_permission_assignment.groups)
}
output "sql_access_service_principals" {
  value = keys(databricks_entitlements.service_principals)
}
