module "workspace" {
  source                            = "../../../modules/azure/databricks-workspace"
  name                              = local.databricks.workspace_name
  resource_group_name               = module.resource_group.name
  location                          = module.resource_group.location
  sku                               = try(local.databricks.sku, "premium")
  managed_resource_group_name       = "rg-${local.name}-databricks-managed"
  virtual_network_id                = module.networking.vnet_id
  public_subnet_name                = module.networking.public_subnet_name
  private_subnet_name               = module.networking.private_subnet_name
  public_subnet_nsg_association_id  = module.networking.public_subnet_nsg_association_id
  private_subnet_nsg_association_id = module.networking.private_subnet_nsg_association_id
  # public_network_access = false needs back_end and CI runners inside the network (cicd.yaml runner).
  public_network_access_enabled = local.private_link.public_network_access
  back_end_private_link_enabled = local.private_link.back_end

  default_storage_firewall_enabled  = local.workspace_storage_firewall
  access_connector_id               = local.workspace_storage_firewall ? module.access_connector.id : null
  storage_account_name              = try(local.workspace_storage.name, null)
  storage_account_sku_name          = try(local.workspace_storage.sku, null)
  infrastructure_encryption_enabled = try(local.workspace_storage.infrastructure_encryption, false)

  cmk_key_vault_id             = local.cmk_enabled ? module.cmk_vault[0].id : null
  managed_services_cmk_key_id  = local.cmk_services ? module.cmk_key[0].id : null
  managed_disk_cmk_enabled     = local.cmk_disks
  managed_disk_cmk_key_id      = local.cmk_disks ? module.cmk_key[0].id : null
  dbfs_root_cmk_enabled        = local.cmk_dbfs_root
  dbfs_root_cmk_key_id         = local.cmk_dbfs_root ? module.cmk_key[0].id : null
  enhanced_security_compliance = local.compliance
  diagnostics_enabled          = local.diagnostics.workspace != null
  diagnostic_category_groups   = local.diagnostics.workspace == null ? [] : [local.diagnostics.workspace]
  log_analytics_workspace_id   = local.log_analytics ? module.log_analytics[0].id : null
  tags                         = local.tags

  # Managed services CMK: AzureDatabricks must be able to use the key before the workspace does.
  depends_on = [module.cmk_vault]
}

locals {
  # Enhanced security & compliance: block only when something is switched on.
  compliance_raw = try(local.databricks.compliance, {})
  compliance = anytrue([
    try(local.compliance_raw.compliance_security_profile, false),
    try(local.compliance_raw.enhanced_security_monitoring, false),
    try(local.compliance_raw.automatic_cluster_update, false),
    ]) ? {
    compliance_security_profile_enabled   = try(local.compliance_raw.compliance_security_profile, false)
    compliance_security_profile_standards = try(local.compliance_raw.standards, [])
    enhanced_security_monitoring_enabled  = try(local.compliance_raw.enhanced_security_monitoring, false)
    automatic_cluster_update_enabled      = try(local.compliance_raw.automatic_cluster_update, false)
  } : null

  # Managed file events (Auto Loader / file arrival triggers): Databricks creates the Event Grid
  # subscription and storage queue on the lake with the access connector identity.
  file_event_roles = local.file_events ? {
    lake-queue         = { scope = module.lake.id, role = "Storage Queue Data Contributor" }
    lake-account       = { scope = module.lake.id, role = "Storage Account Contributor" }
    rg-event-subscribe = { scope = module.resource_group.id, role = "EventGrid EventSubscription Contributor" }
  } : {}
  event_hubs_roles = local.event_hubs_on ? {
    event-hubs-receiver = { scope = module.event_hubs[0].id, role = "Azure Event Hubs Data Receiver" }
  } : {}
}

module "access_connector" {
  source              = "../../../modules/azure/access-connector"
  name                = "dac-${local.name}"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  identity_type       = try(local.storage.access_connector_identity, "SystemAssigned")
  storage_accounts    = { lake = module.lake.id }
  role_assignments    = merge(local.file_event_roles, local.event_hubs_roles)
  tags                = local.tags
}
