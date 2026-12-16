# permission_model = access_policy. Same permissions the secret scope API grants (Get, List),
# so a scope created later causes no drift.
resource "azurerm_key_vault_access_policy" "azure_databricks" {
  count              = var.permission_model == "access_policy" && var.azure_databricks_sp_object_id != null ? 1 : 0
  key_vault_id       = azurerm_key_vault.this.id
  tenant_id          = var.tenant_id
  object_id          = var.azure_databricks_sp_object_id
  secret_permissions = ["Get", "List"]
}

# Extra principals (e.g. the deployer that manages secrets). Static keys.
resource "azurerm_key_vault_access_policy" "this" {
  for_each                = var.permission_model == "access_policy" ? var.access_policies : {}
  key_vault_id            = azurerm_key_vault.this.id
  tenant_id               = var.tenant_id
  object_id               = each.value.object_id
  secret_permissions      = each.value.secret_permissions
  key_permissions         = each.value.key_permissions
  certificate_permissions = each.value.certificate_permissions
}
