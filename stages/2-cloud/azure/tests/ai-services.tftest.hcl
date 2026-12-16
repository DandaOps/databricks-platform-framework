# Azure OpenAI for service credentials: role on the access connector (fixture tests/ai-services).
variables {
  config_dir            = "tests/ai-services"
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

run "azure_openai_user" {
  command = apply
  variables {
    environment = "dev"
  }
  assert {
    condition = (
      keys(azurerm_role_assignment.azure_openai_user) == ["/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-pure-dev-ai/providers/Microsoft.CognitiveServices/accounts/oai-pure-dev"]
      && alltrue([for r in values(azurerm_role_assignment.azure_openai_user) : r.role_definition_name == "Cognitive Services OpenAI User" && r.principal_id == module.access_connector.principal_id])
    )
    error_message = "Cognitive Services OpenAI User for the access connector"
  }
}

run "other_subscription_rejected" {
  command = plan
  variables {
    environment = "test"
  }
  expect_failures = [check.azure_openai_in_env_subscription]
}
