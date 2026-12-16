output "id" {
  value = azurerm_databricks_workspace.this.id
}
output "workspace_id" {
  value = azurerm_databricks_workspace.this.workspace_id
}
output "workspace_url" {
  value = "https://${azurerm_databricks_workspace.this.workspace_url}"
}
output "location" {
  value = azurerm_databricks_workspace.this.location
}
output "managed_resource_group_id" {
  value = azurerm_databricks_workspace.this.managed_resource_group_id
}
output "storage_account_id" {
  value       = "${azurerm_databricks_workspace.this.managed_resource_group_id}/providers/Microsoft.Storage/storageAccounts/${azurerm_databricks_workspace.this.custom_parameters[0].storage_account_name}"
  description = "Workspace (DBFS root) storage account in the managed resource group."
}
