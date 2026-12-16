# Every optional Azure feature switched on (fixture tests/full) and the template configuration.
variables {
  config_dir            = "tests/full"
  deployer_principal_id = "99999999-9999-9999-9999-999999999999"
}

mock_provider "azurerm" {
  mock_resource "azurerm_key_vault_key" {
    defaults = {
      id                      = "https://kv-pure-prod-cmk.vault.azure.net/keys/cmk-databricks/0123456789abcdef0123456789abcdef"
      versionless_id          = "https://kv-pure-prod-cmk.vault.azure.net/keys/cmk-databricks"
      resource_id             = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-pure-prod-cmk/keys/cmk-databricks/versions/0123456789abcdef0123456789abcdef"
      resource_versionless_id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-pure-prod-cmk/keys/cmk-databricks"
    }
  }
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-dac"
      principal_id = "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"
      client_id    = "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb"
    }
  }
  mock_resource "azurerm_eventhub_namespace" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.EventHub/namespaces/evhns-pure-prod" }
  }
  mock_resource "azurerm_data_factory_integration_runtime_azure" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.DataFactory/factories/adf/integrationruntimes/ir-managed-vnet" }
  }
  mock_resource "azurerm_network_watcher" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/NetworkWatcherRG/providers/Microsoft.Network/networkWatchers/NetworkWatcher_westeurope" }
  }
  mock_resource "azurerm_route_table" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/routeTables/rt" }
  }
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
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/log-pure", workspace_id = "56565656-5656-5656-5656-565656565656", location = "westeurope" }
  }
  mock_resource "azurerm_private_dns_zone" {
    defaults = { id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/zone" }
  }
  mock_resource "azurerm_databricks_workspace" {
    defaults = {
      id                        = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg/providers/Microsoft.Databricks/workspaces/dbw"
      workspace_id              = "1111111111111111"
      workspace_url             = "adb-1111111111111111.11.azuredatabricks.net"
      location                  = "westeurope"
      managed_resource_group_id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-pure-databricks-managed"
      managed_disk_identity     = [{ principal_id = "12121212-1212-1212-1212-121212121212", tenant_id = "dddddddd-dddd-dddd-dddd-dddddddddddd", type = "SystemAssigned" }]
      storage_account_identity  = [{ principal_id = "34343434-3434-3434-3434-343434343434", tenant_id = "dddddddd-dddd-dddd-dddd-dddddddddddd", type = "SystemAssigned" }]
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


run "all_options_on" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = length(module.private_endpoint) == 9
    error_message = "lake dfs/blob, kv, kv-cmk, dbw-ui, dbw-auth, dbfs dfs/blob, event hubs"
  }
  assert {
    condition     = length(module.private_dns[0].zone_ids) == 5
    error_message = "dfs, blob, vault, azuredatabricks, servicebus zones"
  }
  assert {
    condition     = length(module.networking.nat_gateway_id[*]) == 1 && output.nat_public_ip == "198.51.100.10"
    error_message = "NAT egress"
  }
  assert {
    condition     = length(module.serverless_nsp) == 1 && output.network_security_perimeter_id != null
    error_message = "serverless NSP"
  }
  assert {
    condition     = length(module.cmk_vault) == 1 && length(module.cmk_key) == 1
    error_message = "CMK vault + key"
  }
  assert {
    condition     = length(module.diagnostics) == 6
    error_message = "lake, kv, kv-cmk, adf, event hubs, nsp diagnostics"
  }
  assert {
    condition     = length(module.flow_log) == 1 && length(module.budget) == 1 && length(module.locks) == 1
    error_message = "flow logs, budget, locks"
  }
  assert {
    condition     = length(module.locks[0].ids) == 4
    error_message = "locks on workspace, lake, key vault, cmk vault"
  }
  assert {
    condition     = output.access_connector_managed_identity_id != null && output.access_connector_principal_id == "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"
    error_message = "user-assigned access connector identity"
  }
  assert {
    condition     = output.event_hubs_namespace == "evhns-pure-prod" && output.file_events
    error_message = "event hubs + file events"
  }
  assert {
    condition     = length(module.data_factory[0].managed_private_endpoint_ids) == 2
    error_message = "ADF managed private endpoints"
  }
  assert {
    condition     = output.location == "westeurope" && output.lake_name == "stpureprodlake"
    error_message = "stage outputs"
  }
}

run "egress_firewall" {
  command = apply
  variables {
    environment = "firewall"
  }
  assert {
    condition     = module.networking.nat_gateway_id == null && output.nat_public_ip == null
    error_message = "no NAT with firewall egress"
  }
  assert {
    condition     = length(module.serverless_nsp) == 0
    error_message = "serverless_access none"
  }
}

run "template_dev" {
  command = apply
  variables {
    config_dir  = "../../../examples/azure"
    environment = "dev"
  }
  assert {
    condition     = length(module.private_endpoint) == 0 && length(module.serverless_nsp) == 0
    error_message = "dev: public networking"
  }
  assert {
    condition     = length(module.key_vault[0].access_policy_ids) == 1 && length(module.cmk_vault) == 0
    error_message = "secret-scope vault uses access policies, no CMK"
  }
  assert {
    condition     = length(module.diagnostics) == 3
    error_message = "lake, key vault, data factory diagnostics"
  }
}

run "template_prod" {
  command = apply
  variables {
    config_dir  = "../../../examples/azure"
    environment = "prod"
  }
  assert {
    condition     = length(module.private_endpoint) == 4
    error_message = "prod: dfs, blob, vault, databricks_ui_api endpoints"
  }
  assert {
    condition     = length(module.serverless_nsp) == 1
    error_message = "prod: NSP for serverless"
  }
}
