output "groups" {
  value = { for k, g in databricks_group.this : k => g.id }
}
output "metastore_admins_group" {
  value = var.metastore_admins_group
}
output "service_principals" {
  value = { for k, s in databricks_service_principal.this : k => { id = s.id, application_id = s.application_id } }
}
output "deployers" {
  value = { for k, s in data.databricks_service_principal.deployer : k => { id = s.id, application_id = s.application_id } }
}
output "bundles" {
  value = { for k, s in data.databricks_service_principal.bundles : k => { id = s.id, application_id = s.application_id } }
}
