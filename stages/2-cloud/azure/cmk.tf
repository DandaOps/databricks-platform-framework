# Customer-managed keys in a separate RBAC vault (purge protection is required for CMK).
# The AzureDatabricks app (managed services) is granted here; the managed disk and DBFS root
# identities are created by the workspace and granted inside the workspace module (same apply).
# Managed services CMK cannot be removed once enabled; DBFS root / disk keys must stay available.
locals {
  cmk_roles = merge(
    {
      deployer = { principal_id = var.deployer_principal_id, role = "Key Vault Crypto Officer" }
    },
    local.cmk_services ? {
      azure-databricks = { principal_id = local.azure_databricks_sp_object_id, role = "Key Vault Crypto Service Encryption User" }
    } : {},
  )
}

module "cmk_vault" {
  count                    = local.cmk_enabled ? 1 : 0
  source                   = "../../../modules/azure/key-vault"
  name                     = local.cmk.key_vault_name
  resource_group_name      = module.resource_group.name
  location                 = module.resource_group.location
  tenant_id                = local.general.tenant_id
  permission_model         = "rbac"
  purge_protection_enabled = true
  # Key creation is a data-plane call: with the firewall on, CI must run inside the network.
  firewall_enabled = try(local.cmk.firewall, false)
  role_assignments = local.cmk_roles
  tags             = local.tags
}

module "cmk_key" {
  count        = local.cmk_enabled ? 1 : 0
  source       = "../../../modules/azure/key-vault-key"
  name         = "cmk-databricks"
  key_vault_id = module.cmk_vault[0].id
  rotate_after = try(local.cmk.rotate_after, "P1Y")
  tags         = local.tags

  # RBAC propagation can take a few minutes; a failed first apply succeeds on retry.
  depends_on = [module.cmk_vault]
}
