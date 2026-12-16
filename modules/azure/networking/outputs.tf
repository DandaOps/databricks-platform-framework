output "vnet_id" {
  value = azurerm_virtual_network.this.id
}
output "public_subnet_name" {
  value = azurerm_subnet.databricks["public"].name
}
output "private_subnet_name" {
  value = azurerm_subnet.databricks["private"].name
}
output "public_subnet_nsg_association_id" {
  value = azurerm_subnet_network_security_group_association.databricks["public"].id
}
output "private_subnet_nsg_association_id" {
  value = azurerm_subnet_network_security_group_association.databricks["private"].id
}
output "private_endpoint_subnet_id" {
  value = try(azurerm_subnet.private_endpoints[0].id, null)
}
output "nat_public_ip" {
  value       = try(azurerm_public_ip.nat[0].ip_address, null)
  description = "Outbound source IP of classic compute (egress_type = nat), e.g. for firewall allowlists."
}
output "nat_gateway_id" {
  value = try(azurerm_nat_gateway.this[0].id, null)
}
