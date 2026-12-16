locals {
  azure_databricks_sp_object_id = try(local.key_vault.azure_databricks_sp_object_id, null)
}

# Secret-scope vault: Vault access policy model (Key Vault-backed scopes do not support RBAC).
module "key_vault" {
  count                         = local.key_vault_enabled ? 1 : 0
  source                        = "../../../modules/azure/key-vault"
  name                          = local.key_vault.name
  resource_group_name           = module.resource_group.name
  location                      = module.resource_group.location
  tenant_id                     = local.general.tenant_id
  permission_model              = try(local.key_vault.permission_model, "access_policy")
  purge_protection_enabled      = try(local.key_vault.purge_protection, true)
  firewall_enabled              = local.private_endpoints
  azure_databricks_sp_object_id = local.azure_databricks_sp_object_id
  # The deployer manages secrets (control plane rights alone do not grant data access).
  access_policies = {
    deployer = {
      object_id          = var.deployer_principal_id
      secret_permissions = ["Get", "List", "Set", "Delete", "Recover"]
    }
  }
  tags = local.tags
}
