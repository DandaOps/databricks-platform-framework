# Identities that Azure creates for CMK: grant them the key on the (RBAC) CMK vault.
# Managed disks: disk encryption set identity. DBFS root: workspace storage account identity.
resource "azurerm_role_assignment" "managed_disk_cmk" {
  count                = var.managed_disk_cmk_enabled ? 1 : 0
  scope                = var.cmk_key_vault_id
  role_definition_name = "Key Vault Crypto Service Encryption User"
  principal_id         = azurerm_databricks_workspace.this.managed_disk_identity[0].principal_id
}

resource "azurerm_role_assignment" "dbfs_root_cmk" {
  count                = var.dbfs_root_cmk_enabled ? 1 : 0
  scope                = var.cmk_key_vault_id
  role_definition_name = "Key Vault Crypto Service Encryption User"
  principal_id         = azurerm_databricks_workspace.this.storage_account_identity[0].principal_id
}

# DBFS root CMK is applied after the storage identity can use the key (same apply).
resource "azurerm_databricks_workspace_root_dbfs_customer_managed_key" "this" {
  count            = var.dbfs_root_cmk_enabled ? 1 : 0
  workspace_id     = azurerm_databricks_workspace.this.id
  key_vault_key_id = var.dbfs_root_cmk_key_id
  depends_on       = [azurerm_role_assignment.dbfs_root_cmk]
}
