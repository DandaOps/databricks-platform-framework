# Stage-3 options switched on (fixture tests/all-options): governance in prod only, NCC + private
# endpoints, egress policy, feature-derived metastore privileges, restricted workspace admins.
variables {
  config_dir = "tests/all-options"
}

mock_provider "databricks" {
  alias = "account"
  mock_resource "databricks_mws_network_connectivity_config" {
    defaults = { network_connectivity_config_id = "ncc-0000" }
  }
}

mock_provider "databricks" {
  alias = "workspace"
}

override_data {
  target = data.terraform_remote_state.account
  values = {
    outputs = {
      groups     = { "platform-admins" = "111", "data-engineers" = "222", "data-analysts" = "333", "metastore-admins" = "444" }
      metastores = { "pure-westeurope" = "12345678-aaaa-bbbb-cccc-1234567890ab" }
      deployers = {
        account = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" }
        dev     = { id = "9000000000000002", application_id = "a0000000-0000-0000-0000-000000000002" }
        prod    = { id = "9000000000000004", application_id = "a0000000-0000-0000-0000-000000000004" }
      }
      bundles            = {}
      service_principals = {}
    }
  }
}

run "prod_governance_env" {
  command = apply
  variables {
    environment = "prod"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        workspace_id            = "3333333333333333"
        workspace_url           = "https://adb-3333333333333333.13.azuredatabricks.net"
        metastore               = "pure-westeurope"
        metastore_auto_assigned = false
        location                = "westeurope"
        lake_id                 = "/subscriptions/33333333-3333-3333-3333-333333333333/resourceGroups/rg-pure-prod-platform/providers/Microsoft.Storage/storageAccounts/stpureprodlake"
      }
    }
  }
  assert {
    condition     = output.governance
    error_message = "prod governs the metastore"
  }
  assert {
    condition     = toset(output.deployer_env_privileges) == toset(["CREATE_CATALOG", "CREATE_EXTERNAL_LOCATION", "CREATE_STORAGE_CREDENTIAL", "CREATE_CONNECTION", "CREATE_SERVICE_CREDENTIAL", "CREATE_SHARE", "CREATE_RECIPIENT"])
    error_message = "privileges derived from features: ${jsonencode(output.deployer_env_privileges)}"
  }
  assert {
    condition     = length(module.governance[0].system_schema_grants) == 6
    error_message = "system schema grants per group/schema"
  }
  assert {
    condition     = output.ncc_id == "ncc-0000" && length(module.serverless_network.private_endpoint_rules) == 2
    error_message = "NCC with dfs + blob endpoints"
  }
}

run "dev_not_governance_env" {
  command = apply
  variables {
    environment = "dev"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        workspace_id            = "1111111111111111"
        workspace_url           = "https://adb-1111111111111111.11.azuredatabricks.net"
        metastore               = "pure-westeurope"
        metastore_auto_assigned = false
        location                = "westeurope"
        lake_id                 = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-pure-dev-platform/providers/Microsoft.Storage/storageAccounts/stpuredevlake"
      }
    }
  }
  assert {
    condition     = !output.governance && length(module.governance) == 0
    error_message = "governance only once per metastore"
  }
  assert {
    condition     = !contains(output.deployer_env_privileges, "CREATE_SHARE") && contains(output.deployer_env_privileges, "CREATE_CONNECTION")
    error_message = "sharing privileges only in the governance environment"
  }
}
