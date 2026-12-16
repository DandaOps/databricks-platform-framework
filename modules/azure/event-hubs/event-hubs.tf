# Event Hubs namespace for streaming sources (Kafka endpoint on Standard and above).
# Entra ID only (no SAS keys); Databricks reads with a Unity Catalog service credential
# (access connector identity → Azure Event Hubs Data Receiver).
resource "azurerm_eventhub_namespace" "this" {
  name                          = var.name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  sku                           = var.sku
  capacity                      = var.capacity
  local_authentication_enabled  = false
  minimum_tls_version           = "1.2"
  public_network_access_enabled = var.public_network_access_enabled
  tags                          = var.tags
}

resource "azurerm_eventhub" "this" {
  for_each          = var.hubs
  name              = each.key
  namespace_id      = azurerm_eventhub_namespace.this.id
  partition_count   = each.value.partitions
  message_retention = each.value.retention_days
}

resource "azurerm_role_assignment" "this" {
  for_each             = var.role_assignments
  scope                = azurerm_eventhub_namespace.this.id
  role_definition_name = each.value.role
  principal_id         = each.value.principal_id
}
