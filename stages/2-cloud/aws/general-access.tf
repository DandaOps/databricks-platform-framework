# general-access.yaml (optional, off by default; custom URLs are Public Preview): General Access interface
# endpoint for inbound PrivateLink through the account-level / custom URL, e.g. disaster-recovery stable
# URLs. 3-registration registers it with the account (databricks_endpoint).
locals {
  general_access = merge(
    { enabled = false, service_name = null, account_host = null, allowed_cidrs = null },
    try(yamldecode(file("${local.env_dir}/general-access.yaml")).general_access, {}),
  )
  general_access_on = local.privatelink && local.general_access.enabled
}

module "general_access" {
  count         = local.general_access_on ? 1 : 0
  source        = "../../../modules/aws/general-access-endpoint"
  name          = local.name
  vpc_id        = module.vpc[0].vpc_id
  subnet_ids    = module.vpc[0].endpoint_subnet_ids
  allowed_cidrs = coalesce(local.general_access.allowed_cidrs, [local.networking.vpc_cidr])
  service_name  = local.general_access.service_name
  account_host  = local.general_access.account_host
}

output "general_access_endpoint" {
  description = "AWS VPC endpoint ID, registered in 3-registration."
  value       = local.general_access_on ? { vpc_endpoint_id = module.general_access[0].vpc_endpoint_id } : null
  precondition {
    condition     = !local.general_access.enabled || local.privatelink
    error_message = "general_access needs a CLASSIC workspace with privatelink.enabled (dedicated endpoint subnets)."
  }
}
