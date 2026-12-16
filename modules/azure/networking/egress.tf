# Explicit egress for the Databricks subnets (default outbound access retirement).
# nat: NAT gateway with one static public IP on both subnets (stable source IP for allowlists).
# firewall: 0.0.0.0/0 → firewall / NVA private IP (hub firewall, managed outside this module).
# The workspace custom_parameters nat_gateway_name / public_ip_name apply to the managed VNet only.
resource "azurerm_public_ip" "nat" {
  count               = var.egress_type == "nat" ? 1 : 0
  name                = "pip-${var.name}-nat"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_nat_gateway" "this" {
  count                   = var.egress_type == "nat" ? 1 : 0
  name                    = "ng-${var.name}"
  resource_group_name     = var.resource_group_name
  location                = var.location
  sku_name                = "Standard"
  idle_timeout_in_minutes = var.nat_idle_timeout_in_minutes
  tags                    = var.tags
}

resource "azurerm_nat_gateway_public_ip_association" "this" {
  count                = var.egress_type == "nat" ? 1 : 0
  nat_gateway_id       = azurerm_nat_gateway.this[0].id
  public_ip_address_id = azurerm_public_ip.nat[0].id
}

resource "azurerm_subnet_nat_gateway_association" "databricks" {
  for_each       = var.egress_type == "nat" ? toset(["public", "private"]) : toset([])
  subnet_id      = azurerm_subnet.databricks[each.key].id
  nat_gateway_id = azurerm_nat_gateway.this[0].id
}
