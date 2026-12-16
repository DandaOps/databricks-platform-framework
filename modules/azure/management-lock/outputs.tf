output "ids" {
  value = { for k, l in azurerm_management_lock.this : k => l.id }
}
