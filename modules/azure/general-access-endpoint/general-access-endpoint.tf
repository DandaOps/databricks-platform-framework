# Inbound Private Link through the account-level (custom) URL: private endpoint to the regional Databricks
# general_access Private Link Service. It stays Pending until it is registered with the account
# (3-registration, databricks_endpoint). Custom URLs are in Public Preview.
resource "azurerm_private_endpoint" "this" {
  name                = "pe-${var.name}-general-access"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-${var.name}-general-access"
    private_connection_resource_id = var.private_link_service_id
    subresource_names              = ["general_access"]
    is_manual_connection           = true
    request_message                = "Databricks general access ${var.name}"
  }
}

# The account-level URL resolves to this endpoint inside the VNet (and networks linked to the zone).
# A failover environment in another region keeps its own endpoint and zone; after a full region outage,
# point clients' DNS at the surviving endpoint.
resource "azurerm_private_dns_zone" "account" {
  count               = var.account_host == null ? 0 : 1
  name                = var.account_host
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "account" {
  count                = var.account_host == null ? 0 : 1
  name                 = "link-${var.name}"
  private_dns_zone_id  = azurerm_private_dns_zone.account[0].id
  virtual_network_id   = var.virtual_network_id
  registration_enabled = false
  tags                 = var.tags
}

resource "azurerm_private_dns_a_record" "account" {
  count               = var.account_host == null ? 0 : 1
  name                = "@"
  private_dns_zone_id = azurerm_private_dns_zone.account[0].id
  ttl                 = 300
  records             = [azurerm_private_endpoint.this.private_service_connection[0].private_ip_address]
  tags                = var.tags
}
