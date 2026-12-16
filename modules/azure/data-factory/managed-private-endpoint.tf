# Managed private endpoints from the ADF managed VNet (e.g. lake dfs + blob).
# Each one stays "Pending" until it is approved on the target resource (storage account →
# Networking → Private endpoint connections, or az network private-endpoint-connection approve);
# azurerm has no resource for that approval.
resource "azurerm_data_factory_managed_private_endpoint" "this" {
  for_each           = var.managed_virtual_network_enabled ? var.managed_private_endpoints : {}
  name               = each.key
  data_factory_id    = azurerm_data_factory.this.id
  target_resource_id = each.value.target_resource_id
  subresource_name   = each.value.subresource
}
