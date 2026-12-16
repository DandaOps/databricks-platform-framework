output "workspace_id" {
  value = databricks_mws_workspaces.this.workspace_id
}
output "workspace_url" {
  value = databricks_mws_workspaces.this.workspace_url
}
output "network_id" {
  value = local.classic ? databricks_mws_networks.this[0].network_id : null
}
output "private_access_settings_id" {
  value = var.privatelink == null ? null : databricks_mws_private_access_settings.this[0].private_access_settings_id
}
