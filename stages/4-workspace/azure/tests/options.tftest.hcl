# Every stage-4 option switched on (fixture tests/all-options): prod = metastore governance environment.
variables {
  config_dir         = "tests/all-options"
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
      deployers  = {}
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

run "prod_all_options" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = output.cluster_policies["sales"] == "bundles-sales" && output.interactive_policies == { sales = "interactive-sales" }
    error_message = "jobs policy for every product, interactive only where enabled"
  }
  assert {
    condition = alltrue([
      module.compute.policy_rules["bundles-sales"].cluster_type.value == "job",
      can(regex(module.compute.policy_rules["bundles-sales"].spark_version.pattern, "15.4.x-cpu-ml-scala2.12")),
      can(regex(module.compute.policy_rules["bundles-sales"].spark_version.pattern, "13.3.x-scala2.12")),
      !can(regex(module.compute.policy_rules["bundles-sales"].spark_version.pattern, "12.2.x-scala2.12")),
      module.compute.policy_rules["bundles-sales"].num_workers.minValue == 0,
      module.compute.policy_rules["bundles-sales"].node_type_id.isOptional,
      module.compute.policy_rules["bundles-sales"].instance_pool_id.values == ["pool-123"],
    ])
    error_message = "jobs policy: cluster_type job, ML/LTS runtimes >= 13.3, single node, pool clusters without node type"
  }
  assert {
    condition     = module.compute.policy_rules["interactive-sales"].cluster_type.value == "all-purpose" && module.compute.policy_rules["interactive-sales"].autotermination_minutes.maxValue == 120
    error_message = "interactive policy with ranged auto-termination"
  }
  assert {
    condition     = module.compute.policy_rules["bundles-ml"].cluster_type.value == "job" && !can(module.compute.policy_rules["bundles-ml"].instance_pool_id)
    error_message = "policy family overrides"
  }
  assert {
    condition     = jsonencode(sort(keys(output.warehouse_ids))) == jsonencode(["wh-classic", "wh-shared"]) && output.instance_pools == { small = "pool-123" }
    error_message = "warehouses + pool"
  }
  assert {
    condition     = output.notification_destinations["platform-alerts"] != null
    error_message = "notification destination platform-alerts"
  }
  assert {
    condition     = output.service_credentials == { events = "svc-pure-prod-events" } && output.foreign_catalogs == { crm = "prod_crm" } && jsonencode(output.shares) == jsonencode(["sales-gold"])
    error_message = "service credential, foreign catalog, share"
  }
  assert {
    condition     = toset(module.security.secret_acls) == toset(["pure-prod/data-engineers", "pure-prod/sales"]) && jsonencode(module.security.token_users) == jsonencode(["data-engineers"])
    error_message = "secret ACLs incl. bundles READ; token ACL"
  }
  assert {
    condition     = toset(module.unity_catalog.bindings) == toset(["sales/4444444444444444", "lake/4444444444444444"]) && module.unity_catalog.file_events
    error_message = "workspace bindings + file events"
  }
  assert {
    condition     = jsonencode(module.workspace_catalog[0].principals) == jsonencode(["platform-admins"]) && module.workspace_settings.legacy_access_disabled && module.workspace_settings.default_catalog == "prod_sales"
    error_message = "workspace catalog lock + legacy settings"
  }
}

run "dev_not_governance_env" {
  command = apply
  variables {
    environment = "dev"
  }
  expect_failures = [check.sharing_in_governance_env]
  assert {
    condition     = length(output.shares) == 0 && output.foreign_catalogs == { crm = "dev_crm" }
    error_message = "sharing only in the governance environment"
  }
}

run "template_defaults" {
  command = apply
  variables {
    config_dir  = "../../../examples/azure"
    environment = "dev"
  }
  assert {
    condition     = output.cluster_policies["sales"] == "bundles-sales" && length(output.interactive_policies) == 0
    error_message = "interactive policy is opt-in"
  }
  assert {
    condition     = jsonencode(keys(output.warehouse_ids)) == jsonencode(["wh-shared"]) && jsonencode(keys(output.notification_destinations)) == jsonencode(["platform-alerts"])
    error_message = "template: wh-shared + platform-alerts in every environment"
  }
  assert {
    condition     = length(module.workspace_catalog) == 0 && !module.workspace_settings.legacy_access_disabled && length(output.shares) == 0
    error_message = "defaults unchanged"
  }
}
