output "id" {
  value       = azurerm_key_vault_key.this.id
  description = "Versioned key ID (Databricks CMK requires a specific version)."
}
output "versionless_id" {
  value = azurerm_key_vault_key.this.versionless_id
}
