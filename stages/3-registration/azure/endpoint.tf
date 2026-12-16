# general-access.yaml (stage-2 file): register the General Access private endpoint from 2-cloud with the
# account. Azure exposes the endpoint's resource GUID only after creation (not in azurerm): copy
# properties.resourceGuid into general-access.yaml resource_guid, then this stage registers it.
locals {
  general_access     = try(yamldecode(file("${local.env_dir}/general-access.yaml")).general_access, {})
  general_access_reg = try(local.general_access.enabled, false) && try(local.general_access.resource_guid, null) != null
}

module "general_access_endpoint" {
  count      = local.general_access_reg ? 1 : 0
  source     = "../../../modules/databricks/endpoint"
  providers  = { databricks = databricks.account }
  account_id = local.account.databricks_account_id
  name       = "${local.account.customer}-${var.environment}-general-access"
  region     = local.cloud.location
  azure_private_endpoint = {
    name          = local.cloud.general_access_endpoint.name
    resource_guid = local.general_access.resource_guid
  }
}

output "general_access_endpoint_id" {
  value = local.general_access_reg ? module.general_access_endpoint[0].endpoint_id : null
}
