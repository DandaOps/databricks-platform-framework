# Azure IR inside the ADF managed virtual network: required for managed private endpoints.
resource "azurerm_data_factory_integration_runtime_azure" "managed_vnet" {
  count                   = var.managed_virtual_network_enabled ? 1 : 0
  name                    = "ir-managed-vnet"
  data_factory_id         = azurerm_data_factory.this.id
  location                = var.location
  virtual_network_enabled = true
  time_to_live_min        = var.integration_runtime_ttl_minutes
}
