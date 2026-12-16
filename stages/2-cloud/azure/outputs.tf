output "workspace_id" {
  value = module.workspace.workspace_id
}
output "workspace_url" {
  value = module.workspace.workspace_url
}
output "access_connector_id" {
  value = module.access_connector.id
}
output "lake_url" {
  value = "abfss://lake@${module.lake.name}.dfs.core.windows.net/"
}
output "key_vault_id" {
  value = local.key_vault_enabled ? module.key_vault[0].id : null
}
output "key_vault_uri" {
  value = local.key_vault_enabled ? module.key_vault[0].vault_uri : null
}
output "data_factory_principal_id" {
  value = local.adf_enabled ? module.data_factory[0].principal_id : null
}
output "metastore" {
  value = local.databricks.metastore
}
output "metastore_auto_assigned" {
  value = try(local.databricks.metastore_auto_assigned, false)
}

# Values for later stages (NCC private endpoint rules, storage/service credentials, file events,
# IP allowlists).
output "location" {
  value       = module.resource_group.location
  description = "Workspace region."
}
output "resource_group_name" {
  value = module.resource_group.name
}
output "workspace_resource_id" {
  value = module.workspace.id
}
output "lake_id" {
  value = module.lake.id
}
output "lake_name" {
  value = module.lake.name
}
output "access_connector_principal_id" {
  value = module.access_connector.principal_id
}
output "access_connector_managed_identity_id" {
  value       = module.access_connector.managed_identity_id
  description = "Set as managed_identity_id on the storage credential when the connector is UserAssigned; null otherwise."
}
output "file_events" {
  value       = local.file_events
  description = "Access connector has the managed file events roles (external location enable_file_events)."
}
output "nat_public_ip" {
  value       = module.networking.nat_public_ip
  description = "Classic compute egress IP (egress.type = nat)."
}
output "event_hubs_namespace" {
  value = local.event_hubs_on ? module.event_hubs[0].name : null
}
output "event_hubs_namespace_id" {
  value = local.event_hubs_on ? module.event_hubs[0].id : null
}
output "network_security_perimeter_id" {
  value = local.serverless_access == "nsp" ? module.serverless_nsp[0].id : null
}
