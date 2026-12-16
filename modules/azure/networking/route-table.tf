# egress_type = firewall: force all internet-bound traffic to the firewall / NVA.
# The firewall must allow the Databricks control plane, metastore, artifact and Event Hubs endpoints.
resource "azurerm_route_table" "egress" {
  count               = var.egress_type == "firewall" ? 1 : 0
  name                = "rt-${var.name}-egress"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  route {
    name                   = "default-to-firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_ip
  }
}

resource "azurerm_subnet_route_table_association" "databricks" {
  for_each       = var.egress_type == "firewall" ? toset(["public", "private"]) : toset([])
  subnet_id      = azurerm_subnet.databricks[each.key].id
  route_table_id = azurerm_route_table.egress[0].id
}
