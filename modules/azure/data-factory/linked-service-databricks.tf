# Optional Azure Databricks linked service with the ADF managed identity (no PAT).
# Default compute is a job cluster per activity (no shared interactive cluster).
resource "azurerm_data_factory_linked_service_azure_databricks" "this" {
  count                    = var.databricks_linked_service_enabled ? 1 : 0
  name                     = "ls-databricks"
  data_factory_id          = azurerm_data_factory.this.id
  adb_domain               = var.databricks_linked_service.workspace_url
  msi_workspace_id         = var.databricks_linked_service.workspace_resource_id
  existing_cluster_id      = var.databricks_linked_service.existing_cluster_id
  integration_runtime_name = var.managed_virtual_network_enabled ? azurerm_data_factory_integration_runtime_azure.managed_vnet[0].name : null

  dynamic "new_cluster_config" {
    for_each = var.databricks_linked_service.existing_cluster_id == null ? [1] : []
    content {
      cluster_version       = var.databricks_linked_service.cluster_version
      node_type             = var.databricks_linked_service.node_type
      min_number_of_workers = 1
      max_number_of_workers = var.databricks_linked_service.max_workers
    }
  }

  depends_on = [azurerm_role_assignment.databricks]
}

# MSI authentication: the factory identity needs Contributor on the workspace resource.
resource "azurerm_role_assignment" "databricks" {
  count                = var.databricks_linked_service_enabled ? 1 : 0
  scope                = var.databricks_linked_service.workspace_resource_id
  role_definition_name = "Contributor"
  principal_id         = azurerm_data_factory.this.identity[0].principal_id
}
