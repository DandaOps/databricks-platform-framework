resource "azurerm_key_vault" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tenant_id           = var.tenant_id
  sku_name            = "standard"
  # Key Vault-backed secret scopes support only the Vault access policy model (not Azure RBAC).
  # Policies are separate azurerm_key_vault_access_policy resources (never inline): the secret scope
  # API adds its own Get/List policy for AzureDatabricks, inline policies would remove it.
  rbac_authorization_enabled    = var.permission_model == "rbac"
  purge_protection_enabled      = var.purge_protection_enabled
  soft_delete_retention_days    = 90
  public_network_access_enabled = var.public_network_access_enabled
  tags                          = var.tags

  # Deny by default; "AzureServices" keeps Key Vault-backed secret scopes and CMK working
  # (the Databricks control plane and storage are trusted Microsoft services).
  network_acls {
    default_action = var.firewall_enabled ? "Deny" : "Allow"
    bypass         = "AzureServices"
    ip_rules       = var.allowed_ip_ranges
  }
}

# Key Vault-backed secret scopes: the AzureDatabricks first-party app reads secrets.
# Its object ID is tenant specific: az ad sp show --id 2ff814a6-3304-4ab8-85cb-cd0e6f879c1d --query id
resource "azurerm_role_assignment" "azure_databricks" {
  count                = var.permission_model == "rbac" && var.azure_databricks_sp_object_id != null ? 1 : 0
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.azure_databricks_sp_object_id
}
