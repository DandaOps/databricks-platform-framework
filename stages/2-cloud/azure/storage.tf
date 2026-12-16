module "lake" {
  source              = "../../../modules/azure/storage-account"
  name                = local.storage.lake_account_name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  replication         = try(local.storage.replication, "ZRS")
  containers          = ["lake"]
  # Private endpoints on: deny public traffic, allow only the access connector (Unity Catalog)
  # through a resource instance rule. Databricks compute reaches the lake via the private endpoints,
  # serverless compute via the network security perimeter (serverless.tf). "AzureServices" bypass
  # stays on: managed file events need trusted Microsoft services (Event Grid).
  network_rules = local.private_endpoints ? {
    resource_access_ids = [module.access_connector.id]
  } : null
  infrastructure_encryption_enabled = try(local.storage.infrastructure_encryption, false)
  blob_delete_retention_days        = try(local.storage.soft_delete.blob_days, null)
  container_delete_retention_days   = try(local.storage.soft_delete.container_days, null)
  lifecycle_rules                   = try(local.storage.lifecycle_rules, null) == null ? {} : local.storage.lifecycle_rules
  tags                              = local.tags
}
