# Serverless compute → lake behind its firewall: network security perimeter in transition mode
# with the regional AzureDatabricksServerless service tag (storage in the workspace region only).
# Private connectivity instead (NCC private endpoint rules) is an account-level setting (stage 1/3).
module "serverless_nsp" {
  count               = local.serverless_access == "nsp" ? 1 : 0
  source              = "../../../modules/azure/network-security-perimeter"
  name                = local.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  service_tags        = try(local.networking.serverless_service_tags, ["AzureDatabricksServerless.${local.general.location}"])
  resources           = { lake = module.lake.id }
  tags                = local.tags
}
