# Resource logs (and optional metrics) of one resource → Log Analytics.
resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = var.name
  target_resource_id         = var.target_resource_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = toset(var.category_groups)
    content {
      category_group = enabled_log.value
    }
  }
  dynamic "enabled_log" {
    for_each = toset(var.categories)
    content {
      category = enabled_log.value
    }
  }
  dynamic "enabled_metric" {
    for_each = toset(var.metrics)
    content {
      category = enabled_metric.value
    }
  }
}
