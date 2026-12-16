output "id" {
  value = azurerm_log_analytics_workspace.this.id
}
output "workspace_id" {
  value       = azurerm_log_analytics_workspace.this.workspace_id
  description = "Workspace (customer) GUID, e.g. for traffic analytics."
}
output "location" {
  value = azurerm_log_analytics_workspace.this.location
}
