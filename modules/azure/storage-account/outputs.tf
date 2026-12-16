output "id" {
  value = azurerm_storage_account.this.id
}
output "name" {
  value = azurerm_storage_account.this.name
}
output "containers" {
  value = [for c in azurerm_storage_container.this : c.name]
}
output "network_rules" {
  value = azurerm_storage_account.this.network_rules
}
