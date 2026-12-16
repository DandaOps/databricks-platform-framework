variables {
  config_dir = "../../../examples/azure"
}

mock_provider "databricks" {
  mock_resource "databricks_cluster_policy" {
    defaults = { id = "ABC123" }
  }
}

override_data {
  target = data.terraform_remote_state.account
  values = {
    outputs = {
      groups     = { "platform-admins" = "111", "data-engineers" = "222", "data-analysts" = "333", "metastore-admins" = "444" }
      metastores = { "pure-westeurope" = "12345678-aaaa-bbbb-cccc-1234567890ab", "pure-eu-central-1" = "12345678-aaaa-bbbb-cccc-1234567890ab" }
      deployers = {
        account = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" }
        dev     = { id = "9000000000000002", application_id = "a0000000-0000-0000-0000-000000000002" }
        test    = { id = "9000000000000003", application_id = "a0000000-0000-0000-0000-000000000003" }
        prod    = { id = "9000000000000004", application_id = "a0000000-0000-0000-0000-000000000004" }
      }
      bundles = {
        "sales-dev"  = { id = "9100000000000002", application_id = "b0000000-0000-0000-0000-000000000002" }
        "sales-test" = { id = "9100000000000003", application_id = "b0000000-0000-0000-0000-000000000003" }
        "sales-prod" = { id = "9100000000000004", application_id = "b0000000-0000-0000-0000-000000000004" }
      }
      service_principals = {}
    }
  }
}

run "prod_full" {
  command = apply
  variables {
    environment = "prod"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        workspace_url       = "https://adb-3333333333333333.13.azuredatabricks.net"
        access_connector_id = "/subscriptions/3/resourceGroups/rg/providers/Microsoft.Databricks/accessConnectors/dac-pure-prod"
        lake_url            = "abfss://lake@stpureprodlake.dfs.core.windows.net/"
        key_vault_id        = "/subscriptions/3/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-pure-prod"
        key_vault_uri       = "https://kv-pure-prod.vault.azure.net/"
      }
    }
  }
  assert {
    condition     = output.catalogs["sales"] == "prod_sales"
    error_message = "catalog name <env>_<product>"
  }
  assert {
    condition     = output.landing_volumes["sales"] == "/Volumes/prod_sales/landing/files/"
    error_message = output.landing_volumes["sales"]
  }
  assert {
    condition     = module.unity_catalog.storage_credential_name == "sc-pure-prod-lake"
    error_message = "credential"
  }
  assert {
    condition     = output.cluster_policies["sales"] == "bundles-sales"
    error_message = "DAB looks up the policy by this name"
  }
  assert {
    condition     = length(module.security.secret_scopes) == 1
    error_message = "KV scope"
  }
}

run "dev_no_ip_lists" {
  command = apply
  variables {
    environment = "dev"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        workspace_url       = "https://adb-1111111111111111.11.azuredatabricks.net"
        access_connector_id = "/subscriptions/2/resourceGroups/rg/providers/Microsoft.Databricks/accessConnectors/dac-pure-dev"
        lake_url            = "abfss://lake@stpuredevlake.dfs.core.windows.net/"
        key_vault_id        = "/subscriptions/2/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-pure-dev"
        key_vault_uri       = "https://kv-pure-dev.vault.azure.net/"
      }
    }
  }
  assert {
    condition     = output.catalogs["sales"] == "dev_sales"
    error_message = "dev catalog"
  }
}
