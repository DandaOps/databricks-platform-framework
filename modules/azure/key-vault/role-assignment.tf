# permission_model = rbac: data-plane roles on this vault (e.g. CMK: Key Vault Crypto Service Encryption User).
resource "azurerm_role_assignment" "this" {
  for_each             = var.permission_model == "rbac" ? var.role_assignments : {}
  scope                = azurerm_key_vault.this.id
  role_definition_name = each.value.role
  principal_id         = each.value.principal_id
}
