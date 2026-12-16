variables {
  config_dir            = "../../../examples/azure"
  deployer_principal_id = "99999999-9999-9999-9999-999999999999"
}

mock_provider "azurerm" {
  mock_resource "azurerm_nat_gateway" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/natGateways/ng" }
  }
  mock_resource "azurerm_public_ip" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/pip", ip_address = "198.51.100.10" }
  }
  mock_resource "azurerm_network_security_perimeter" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/networkSecurityPerimeters/nsp" }
  }
  mock_resource "azurerm_network_security_perimeter_profile" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/networkSecurityPerimeters/nsp/profiles/databricks" }
  }
  mock_resource "azurerm_resource_group" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-pure-platform" }
  }
  mock_resource "azurerm_virtual_network" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet" }
  }
  mock_resource "azurerm_subnet" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet" }
  }
  mock_resource "azurerm_network_security_group" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/networkSecurityGroups/nsg" }
  }
  mock_resource "azurerm_subnet_network_security_group_association" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet" }
  }
  mock_resource "azurerm_storage_account" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/stpurelake" }
  }
  mock_resource "azurerm_key_vault" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-pure", vault_uri = "https://kv-pure.vault.azure.net/" }
  }
  mock_resource "azurerm_log_analytics_workspace" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/log-pure" }
  }
  mock_resource "azurerm_private_dns_zone" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/zone" }
  }
  mock_resource "azurerm_databricks_workspace" {
    defaults = {
      id            = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Databricks/workspaces/dbw"
      workspace_id  = "1111111111111111"
      workspace_url = "adb-1111111111111111.11.azuredatabricks.net"
    }
  }
  mock_resource "azurerm_databricks_access_connector" {
    defaults = {
      id       = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Databricks/accessConnectors/dac"
      identity = { type = "SystemAssigned", principal_id = "cccccccc-cccc-cccc-cccc-cccccccccccc", tenant_id = "dddddddd-dddd-dddd-dddd-dddddddddddd" }
    }
  }
  mock_resource "azurerm_data_factory" {
    defaults = {
      id       = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.DataFactory/factories/adf"
      identity = { type = "SystemAssigned", principal_id = "ffffffff-ffff-ffff-ffff-ffffffffffff", tenant_id = "dddddddd-dddd-dddd-dddd-dddddddddddd", identity_ids = [] }
    }
  }
}

run "dev_public_network" {
  command = apply
  variables {
    environment = "dev"
  }
  assert {
    condition     = output.workspace_url == "https://adb-1111111111111111.11.azuredatabricks.net"
    error_message = "workspace url"
  }
  assert {
    condition     = output.lake_url == "abfss://lake@stpuredevlake.dfs.core.windows.net/"
    error_message = output.lake_url
  }
  assert {
    condition     = length(module.private_endpoint) == 0 && length(module.private_dns) == 0
    error_message = "dev: no private endpoints"
  }
  assert {
    condition     = module.workspace.workspace_id != null && output.metastore_auto_assigned == true
    error_message = "dev metastore_auto_assigned"
  }
  assert {
    condition     = length(module.data_factory) == 1 && length(module.key_vault) == 1 && length(module.log_analytics) == 1
    error_message = "optional features on in dev example"
  }
}

run "prod_private" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = length(module.private_endpoint) == 4
    error_message = "prod: dfs, blob, vault, databricks_ui_api endpoints"
  }
  assert {
    condition     = length(module.private_dns[0].zone_ids) == 4
    error_message = "4 private DNS zones"
  }
  assert {
    condition     = module.lake.id != null && output.metastore_auto_assigned == false
    error_message = "prod"
  }
  assert {
    condition     = one(module.lake.network_rules[*].default_action) == "Deny"
    error_message = "prod lake: deny public traffic"
  }
}

run "all_optional_features_off" {
  command = apply
  variables {
    config_dir  = "tests/minimal"
    environment = "dev"
  }
  assert {
    condition     = length(module.key_vault) == 0 && length(module.log_analytics) == 0 && length(module.data_factory) == 0 && length(module.private_endpoint) == 0
    error_message = "features off"
  }
  assert {
    condition     = output.key_vault_id == null && output.data_factory_principal_id == null
    error_message = "null outputs when off"
  }
  assert {
    condition     = length(module.lake.network_rules) == 0
    error_message = "no network rules without private endpoints"
  }
}
