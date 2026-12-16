resource "azurerm_virtual_network" "this" {
  name                = "vnet-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = [var.vnet_cidr]
  tags                = var.tags
}

resource "azurerm_network_security_group" "databricks" {
  name                = "nsg-${var.name}-databricks"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

# Databricks VNet injection: two delegated subnets (host/public + container/private).
resource "azurerm_subnet" "databricks" {
  for_each             = { public = var.public_subnet_cidr, private = var.private_subnet_cidr }
  name                 = "snet-${var.name}-databricks-${each.key}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [each.value]
  # Default outbound access is retired for new subnets: egress goes through the NAT gateway or
  # the firewall route (egress.tf). null keeps the provider default when egress_type = none.
  default_outbound_access_enabled = var.egress_type == "none" ? null : false

  delegation {
    name = "databricks"
    service_delegation {
      name = "Microsoft.Databricks/workspaces"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action",
        "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
        "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
      ]
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "databricks" {
  for_each                  = azurerm_subnet.databricks
  subnet_id                 = each.value.id
  network_security_group_id = azurerm_network_security_group.databricks.id
}

# Optional subnet for private endpoints (storage, key vault, workspace front-end).
resource "azurerm_subnet" "private_endpoints" {
  count                = var.private_endpoint_subnet_cidr == null ? 0 : 1
  name                 = "snet-${var.name}-private-endpoints"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.private_endpoint_subnet_cidr]
}
