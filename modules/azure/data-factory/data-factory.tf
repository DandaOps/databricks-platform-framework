# Ingestion only: ADF writes files into the landing volume path; Databricks jobs start on file arrival.
# public_network_enabled = false also locks ADF Studio out unless ADF has its own private endpoints
# (portal + dataFactory, not managed here): keep it true unless users reach ADF privately.
resource "azurerm_data_factory" "this" {
  name                            = var.name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  public_network_enabled          = var.public_network_enabled
  managed_virtual_network_enabled = var.managed_virtual_network_enabled
  tags                            = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "lake" {
  scope                = var.lake_storage_account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_data_factory.this.identity[0].principal_id
}
