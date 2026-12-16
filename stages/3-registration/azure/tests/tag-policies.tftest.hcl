# metastores.yaml tag_policies with assigners/managers (fixture tests/tag-policies): one account rule set
# per governed tag in the governance environment.
variables {
  config_dir = "tests/tag-policies"
}

mock_provider "databricks" {
  alias = "account"
  mock_resource "databricks_mws_network_connectivity_config" {
    defaults = { network_connectivity_config_id = "ncc-0000" }
  }
}

mock_provider "databricks" {
  alias = "workspace"
  mock_resource "databricks_tag_policy" {
    defaults = { id = "tp-0000" }
  }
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
    condition     = jsonencode(sort(keys(module.tag_policy_access[0].rule_sets))) == jsonencode(sort(keys(module.governance[0].tag_policy_ids)))
    error_message = "one rule set per governed tag"
  }
  assert {
    condition     = module.tag_policy_access[0].rule_sets["cost-center"] == "accounts/00000000-0000-0000-0000-000000000000/tagPolicies/tp-0000/ruleSets/default"
    error_message = "rule set named by tag policy ID"
  }
}

run "dev_no_rule_sets" {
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
    condition     = length(module.tag_policy_access) == 0
    error_message = "tag policy access only in the governance environment"
  }
}
