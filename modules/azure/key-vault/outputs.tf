output "id" {
  value = azurerm_key_vault.this.id
}
output "vault_uri" {
  value = azurerm_key_vault.this.vault_uri
}
output "name" {
  value = azurerm_key_vault.this.name
}
output "access_policy_ids" {
  value       = { for k, p in azurerm_key_vault_access_policy.this : k => p.id }
  description = "Use in depends_on before data-plane operations."
}
output "role_assignment_ids" {
  value       = { for k, r in azurerm_role_assignment.this : k => r.id }
  description = "Use in depends_on before data-plane operations."
}
