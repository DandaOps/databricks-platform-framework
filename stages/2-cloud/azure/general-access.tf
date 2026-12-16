# general-access.yaml (optional, off by default; custom URLs are Public Preview): General Access private
# endpoint for inbound Private Link through the account-level / custom URL, e.g. disaster-recovery stable
# URLs. 3-registration registers it with the account (databricks_endpoint).
locals {
  general_access = merge(
    { enabled = false, private_link_service_id = null, account_host = null },
    try(yamldecode(file("${local.env_dir}/general-access.yaml")).general_access, {}),
  )
}

module "general_access" {
  count                   = local.general_access.enabled ? 1 : 0
  source                  = "../../../modules/azure/general-access-endpoint"
  name                    = local.name
  resource_group_name     = module.resource_group.name
  location                = module.resource_group.location
  subnet_id               = module.networking.private_endpoint_subnet_id
  virtual_network_id      = module.networking.vnet_id
  private_link_service_id = local.general_access.private_link_service_id
  account_host            = local.general_access.account_host
  tags                    = local.tags
}

output "general_access_endpoint" {
  description = "Name for the registration in 3-registration (with resource_guid from general-access.yaml)."
  value       = local.general_access.enabled ? { name = module.general_access[0].name, id = module.general_access[0].id, private_ip = module.general_access[0].private_ip_address } : null
  precondition {
    condition     = !local.general_access.enabled || length(local.private_endpoint_targets_static) > 0
    error_message = "general_access needs the private endpoint subnet (networking.yaml private_endpoints or private_link)."
  }
}
