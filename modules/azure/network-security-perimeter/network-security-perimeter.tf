# Serverless compute → firewalled storage in the workspace region: associate the storage account
# with a network security perimeter and allow the AzureDatabricksServerless service tag.
# Transition mode ("Learning") evaluates NSP rules first and then falls back to the resource
# firewall; keep the storage public network access on "Enabled from selected networks".
resource "azurerm_network_security_perimeter" "this" {
  name                = "nsp-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_network_security_perimeter_profile" "this" {
  name                          = "databricks"
  network_security_perimeter_id = azurerm_network_security_perimeter.this.id
}

resource "azurerm_network_security_perimeter_access_rule" "serverless" {
  name                                  = "allow-databricks-serverless"
  network_security_perimeter_profile_id = azurerm_network_security_perimeter_profile.this.id
  direction                             = "Inbound"
  service_tags                          = var.service_tags
}

resource "azurerm_network_security_perimeter_association" "this" {
  for_each                              = var.resources
  name                                  = each.key
  network_security_perimeter_profile_id = azurerm_network_security_perimeter_profile.this.id
  resource_id                           = each.value
  access_mode                           = var.access_mode
}
