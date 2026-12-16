module "log_analytics" {
  count               = local.log_analytics ? 1 : 0
  source              = "../../../modules/azure/log-analytics"
  name                = local.monitoring.log_analytics.name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  retention_in_days   = try(local.monitoring.log_analytics.retention_days, 30)
  tags                = local.tags
}

locals {
  # Resource logs → Log Analytics: category group per resource (allLogs | audit), null = off.
  diagnostics_yaml = try(local.monitoring.diagnostics, null) == null ? {} : local.monitoring.diagnostics
  diagnostics = {
    for k, d in {
      workspace                  = "allLogs"
      lake                       = "audit"
      key_vault                  = "audit"
      cmk_vault                  = "audit"
      data_factory               = "allLogs"
      event_hubs                 = "allLogs"
      network_security_perimeter = "allLogs"
    } : k => local.log_analytics ? lookup(local.diagnostics_yaml, k, d) : null
  }
  # Static keys; the workspace setting lives in the workspace module.
  diagnostic_targets = merge(
    local.diagnostics.lake != null ? { lake = "blob" } : {},
    local.diagnostics.key_vault != null && local.key_vault_enabled ? { key_vault = "kv" } : {},
    local.diagnostics.cmk_vault != null && local.cmk_enabled ? { cmk_vault = "kv-cmk" } : {},
    local.diagnostics.data_factory != null && local.adf_enabled ? { data_factory = "adf" } : {},
    local.diagnostics.event_hubs != null && local.event_hubs_on ? { event_hubs = "evh" } : {},
    local.diagnostics.network_security_perimeter != null && local.serverless_access == "nsp" ? { network_security_perimeter = "nsp" } : {},
  )
  diagnostic_target_ids = {
    lake                       = "${module.lake.id}/blobServices/default"
    key_vault                  = try(module.key_vault[0].id, null)
    cmk_vault                  = try(module.cmk_vault[0].id, null)
    data_factory               = try(module.data_factory[0].id, null)
    event_hubs                 = try(module.event_hubs[0].id, null)
    network_security_perimeter = try(module.serverless_nsp[0].id, null)
  }
}

module "diagnostics" {
  for_each                   = local.diagnostic_targets
  source                     = "../../../modules/azure/diagnostic-setting"
  name                       = "diag-${local.name}-${each.value}"
  target_resource_id         = local.diagnostic_target_ids[each.key]
  log_analytics_workspace_id = module.log_analytics[0].id
  category_groups            = [local.diagnostics[each.key]]
}

# Optional VNet flow logs to a dedicated storage account (+ traffic analytics in Log Analytics).
locals {
  flow_logs         = try(local.monitoring.flow_logs, {})
  flow_logs_enabled = try(local.flow_logs.enabled, false)
}

module "flow_log_storage" {
  count               = local.flow_logs_enabled ? 1 : 0
  source              = "../../../modules/azure/storage-account"
  name                = local.flow_logs.storage_account_name
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  replication         = "LRS"
  hns_enabled         = false
  # Network Watcher writes as a trusted Microsoft service.
  network_rules = local.private_endpoints ? {} : null
  tags          = local.tags
}

module "flow_log" {
  count                               = local.flow_logs_enabled ? 1 : 0
  source                              = "../../../modules/azure/flow-log"
  name                                = "fl-${local.name}-vnet"
  location                            = module.resource_group.location
  target_resource_id                  = module.networking.vnet_id
  storage_account_id                  = module.flow_log_storage[0].id
  network_watcher_name                = try(local.flow_logs.network_watcher_name, "NetworkWatcher_${local.general.location}")
  network_watcher_resource_group_name = try(local.flow_logs.network_watcher_resource_group, "NetworkWatcherRG")
  create_network_watcher              = try(local.flow_logs.create_network_watcher, false)
  retention_days                      = try(local.flow_logs.retention_days, 30)
  traffic_analytics = local.log_analytics && try(local.flow_logs.traffic_analytics, false) ? {
    workspace_id          = module.log_analytics[0].workspace_id
    workspace_region      = module.log_analytics[0].location
    workspace_resource_id = module.log_analytics[0].id
  } : null
  tags = local.tags
}
