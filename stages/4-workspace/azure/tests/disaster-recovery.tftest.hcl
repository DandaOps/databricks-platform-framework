# disaster-recovery.yaml ON (fixture tests/disaster-recovery): prod is in a managed-DR pair.
variables {
  config_dir         = "tests/disaster-recovery"
  connection_secrets = { crm = { user = "reader", password = "not-a-secret" } } # gitleaks:allow (test dummy)
}

mock_provider "databricks" {
  mock_resource "databricks_cluster_policy" {
    defaults = { id = "ABC123" }
  }
  mock_resource "databricks_instance_pool" {
    defaults = { id = "pool-123" }
  }
}

override_data {
  target = data.terraform_remote_state.account
  values = {
    outputs = {
      groups     = { "platform-admins" = "111", "data-engineers" = "222", "data-analysts" = "333", "metastore-admins" = "444" }
      metastores = { "pure-westeurope" = "12345678-aaaa-bbbb-cccc-1234567890ab" }
      deployers  = { account = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" } }
      bundles = {
        "sales-dev"  = { id = "9100000000000002", application_id = "b0000000-0000-0000-0000-000000000002" }
        "sales-prod" = { id = "9100000000000004", application_id = "b0000000-0000-0000-0000-000000000004" }
        "ml-dev"     = { id = "9200000000000002", application_id = "c0000000-0000-0000-0000-000000000002" }
        "ml-prod"    = { id = "9200000000000004", application_id = "c0000000-0000-0000-0000-000000000004" }
      }
      service_principals = {}
    }
  }
}

override_data {
  target = data.terraform_remote_state.cloud
  values = {
    outputs = {
      workspace_url                        = "https://adb-3333333333333333.13.azuredatabricks.net"
      access_connector_id                  = "/subscriptions/3/resourceGroups/rg/providers/Microsoft.Databricks/accessConnectors/dac-pure-prod"
      access_connector_managed_identity_id = null
      lake_url                             = "abfss://lake@stpureprodlake.dfs.core.windows.net/"
      lake_id                              = "/subscriptions/33333333-3333-3333-3333-333333333333/resourceGroups/rg-pure-prod-platform/providers/Microsoft.Storage/storageAccounts/stpureprodlake"
      resource_group_name                  = "rg-pure-prod-platform"
      file_events                          = true
      key_vault_id                         = "/subscriptions/3/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-pure-prod"
      key_vault_uri                        = "https://kv-pure-prod.vault.azure.net/"
    }
  }
}

run "dr_pair_member" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = databricks_grant.dr_deployer_account[0].principal == "a0000000-0000-0000-0000-000000000001" && toset(databricks_grant.dr_deployer_account[0].privileges) == toset(["ALL_PRIVILEGES"])
    error_message = "deployer-account ALL PRIVILEGES on the lake external location"
  }
  assert {
    condition     = databricks_grant.dr_deployer_account[0].external_location == module.unity_catalog.external_location_name
    error_message = "grant on the lake external location"
  }
}

run "template_defaults" {
  command = apply
  variables {
    config_dir  = "../../../examples/azure"
    environment = "dev"
  }
  assert {
    condition     = length(databricks_grant.dr_deployer_account) == 0
    error_message = "off by default"
  }
}
