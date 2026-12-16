# VNet flow logs (NSG flow logs are retired). One Network Watcher per region and subscription:
# Azure usually creates NetworkWatcher_<region> in NetworkWatcherRG automatically, so the default
# is to reference it; create_network_watcher = true only where automatic creation is disabled.
resource "azurerm_network_watcher" "this" {
  count               = var.create_network_watcher ? 1 : 0
  name                = var.network_watcher_name
  resource_group_name = var.network_watcher_resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_network_watcher_flow_log" "this" {
  name                 = var.name
  network_watcher_name = var.create_network_watcher ? azurerm_network_watcher.this[0].name : var.network_watcher_name
  resource_group_name  = var.network_watcher_resource_group_name
  location             = var.location
  target_resource_id   = var.target_resource_id
  storage_account_id   = var.storage_account_id
  enabled              = true
  version              = 2
  tags                 = var.tags

  retention_policy {
    enabled = var.retention_days > 0
    days    = var.retention_days
  }

  dynamic "traffic_analytics" {
    for_each = var.traffic_analytics == null ? [] : [var.traffic_analytics]
    content {
      enabled               = true
      workspace_id          = traffic_analytics.value.workspace_id
      workspace_region      = traffic_analytics.value.workspace_region
      workspace_resource_id = traffic_analytics.value.workspace_resource_id
      interval_in_minutes   = 10
    }
  }
}
