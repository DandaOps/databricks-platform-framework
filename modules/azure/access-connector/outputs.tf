output "id" {
  value = azurerm_databricks_access_connector.this.id
}
output "principal_id" {
  value = local.principal_id
}
output "managed_identity_id" {
  value       = try(azurerm_user_assigned_identity.this[0].id, null)
  description = "User-assigned identity resource ID (storage credential managed_identity_id); null for SystemAssigned."
}
