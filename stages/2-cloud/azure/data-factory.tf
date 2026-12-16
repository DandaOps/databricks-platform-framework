locals {
  adf_managed_vnet = local.adf_enabled && try(local.data_factory.managed_vnet, false)
  adf_databricks   = local.adf_enabled && try(local.data_factory.databricks_linked_service.enabled, false)
}

module "data_factory" {
  count                   = local.adf_enabled ? 1 : 0
  source                  = "../../../modules/azure/data-factory"
  name                    = local.data_factory.name
  resource_group_name     = module.resource_group.name
  location                = module.resource_group.location
  lake_storage_account_id = module.lake.id
  # false locks ADF Studio out unless ADF has its own private endpoints (not managed here).
  public_network_enabled          = try(local.data_factory.public_network_enabled, true)
  managed_virtual_network_enabled = local.adf_managed_vnet
  # Lake through managed private endpoints (approve them on the storage account after apply).
  managed_private_endpoints = local.adf_managed_vnet && try(local.data_factory.managed_private_endpoints, false) ? {
    lake-dfs  = { target_resource_id = module.lake.id, subresource = "dfs" }
    lake-blob = { target_resource_id = module.lake.id, subresource = "blob" }
  } : {}
  databricks_linked_service_enabled = local.adf_databricks
  databricks_linked_service = local.adf_databricks ? {
    workspace_resource_id = module.workspace.id
    workspace_url         = module.workspace.workspace_url
    existing_cluster_id   = try(local.data_factory.databricks_linked_service.existing_cluster_id, null)
    cluster_version       = try(local.data_factory.databricks_linked_service.cluster_version, "17.3.x-scala2.13")
    node_type             = try(local.data_factory.databricks_linked_service.node_type, "Standard_D4ds_v5")
    max_workers           = try(local.data_factory.databricks_linked_service.max_workers, 2)
  } : null
  tags = local.tags
}
