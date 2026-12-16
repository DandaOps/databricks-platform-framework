# Optional streaming source. Databricks reads with a Unity Catalog service credential on the
# access connector (Azure Event Hubs Data Receiver, databricks.tf).
module "event_hubs" {
  count                         = local.event_hubs_on ? 1 : 0
  source                        = "../../../modules/azure/event-hubs"
  name                          = local.event_hubs.namespace_name
  resource_group_name           = module.resource_group.name
  location                      = module.resource_group.location
  sku                           = try(local.event_hubs.sku, "Standard")
  capacity                      = try(local.event_hubs.capacity, 1)
  public_network_access_enabled = !local.private_endpoints
  hubs                          = try(local.event_hubs.hubs, null) == null ? {} : local.event_hubs.hubs
  tags                          = local.tags
}
