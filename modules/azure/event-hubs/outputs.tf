output "id" {
  value = azurerm_eventhub_namespace.this.id
}
output "name" {
  value = azurerm_eventhub_namespace.this.name
}
output "hubs" {
  value = [for h in azurerm_eventhub.this : h.name]
}
