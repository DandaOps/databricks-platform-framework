output "id" {
  value = azurerm_data_factory.this.id
}
output "principal_id" {
  value = azurerm_data_factory.this.identity[0].principal_id
}
output "managed_private_endpoint_ids" {
  value = { for k, e in azurerm_data_factory_managed_private_endpoint.this : k => e.id }
}
