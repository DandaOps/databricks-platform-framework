module "networking" {
  source                       = "../../../modules/azure/networking"
  name                         = local.name
  resource_group_name          = module.resource_group.name
  location                     = module.resource_group.location
  vnet_cidr                    = local.networking.vnet_cidr
  public_subnet_cidr           = local.networking.public_subnet
  private_subnet_cidr          = local.networking.private_subnet
  private_endpoint_subnet_cidr = length(local.private_endpoint_targets_static) > 0 ? local.networking.private_endpoints.subnet : null
  egress_type                  = local.egress_type
  firewall_ip                  = try(local.networking.egress.firewall_ip, null)
  tags                         = local.tags
}

module "private_dns" {
  count               = length(local.dns_zones) > 0 ? 1 : 0
  source              = "../../../modules/azure/private-dns"
  name                = local.name
  resource_group_name = module.resource_group.name
  virtual_network_id  = module.networking.vnet_id
  zones               = local.dns_zones
  tags                = local.tags
}

locals {
  # Keys and zones only (static YAML); resource IDs are added below.
  private_endpoint_targets_static = merge(
    local.private_endpoints ? {
      "${local.name}-lake-dfs"  = { target = "lake", subresource = "dfs", zone = "privatelink.dfs.core.windows.net" }
      "${local.name}-lake-blob" = { target = "lake", subresource = "blob", zone = "privatelink.blob.core.windows.net" }
    } : {},
    local.private_endpoints && local.key_vault_enabled ? {
      "${local.name}-kv" = { target = "key_vault", subresource = "vault", zone = "privatelink.vaultcore.azure.net" }
    } : {},
    local.private_endpoints && local.cmk_enabled ? {
      "${local.name}-kv-cmk" = { target = "cmk_vault", subresource = "vault", zone = "privatelink.vaultcore.azure.net" }
    } : {},
    # Back-end (classic compute → control plane) and front-end (users in this VNet or peered/transit
    # networks; the transit hub itself is out of scope) share one databricks_ui_api endpoint.
    local.ui_api_endpoint ? {
      "${local.name}-dbw-ui" = { target = "workspace", subresource = "databricks_ui_api", zone = "privatelink.azuredatabricks.net" }
    } : {},
    # SSO callbacks for front-end private access: one per region and private DNS zone.
    local.private_link.browser_authentication ? {
      "${local.name}-dbw-auth" = { target = "workspace", subresource = "browser_authentication", zone = "privatelink.azuredatabricks.net" }
    } : {},
    # Workspace storage firewall: classic compute reaches the DBFS root through these endpoints.
    local.workspace_storage_firewall ? {
      "${local.name}-dbfs-dfs"  = { target = "workspace_storage", subresource = "dfs", zone = "privatelink.dfs.core.windows.net" }
      "${local.name}-dbfs-blob" = { target = "workspace_storage", subresource = "blob", zone = "privatelink.blob.core.windows.net" }
    } : {},
    local.private_endpoints && local.event_hubs_on ? {
      "${local.name}-evh" = { target = "event_hubs", subresource = "namespace", zone = "privatelink.servicebus.windows.net" }
    } : {},
  )
  private_endpoint_resource_ids = {
    lake              = module.lake.id
    key_vault         = try(module.key_vault[0].id, null)
    cmk_vault         = try(module.cmk_vault[0].id, null)
    workspace         = module.workspace.id
    workspace_storage = module.workspace.storage_account_id
    event_hubs        = try(module.event_hubs[0].id, null)
  }
}

module "private_endpoint" {
  for_each            = local.private_endpoint_targets_static
  source              = "../../../modules/azure/private-endpoint"
  name                = each.key
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  subnet_id           = module.networking.private_endpoint_subnet_id
  resource_id         = local.private_endpoint_resource_ids[each.value.target]
  subresource         = each.value.subresource
  private_dns_zone_id = module.private_dns[0].zone_ids[each.value.zone]
  tags                = local.tags
}
