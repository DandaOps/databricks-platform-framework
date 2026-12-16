# disaster-recovery.yaml + general-access.yaml ON (fixture tests/disaster-recovery): environment dr in
# northeurope protects prod in westeurope; stable URL, failover group with UC replication, NCC private
# endpoints to both lakes in both NCCs, General Access endpoint registration.
variables {
  config_dir  = "tests/disaster-recovery"
  environment = "dr"
}

mock_provider "databricks" {
  alias = "account"
  mock_resource "databricks_mws_network_connectivity_config" {
    defaults = { network_connectivity_config_id = "ncc-dr" }
  }
  mock_resource "databricks_disaster_recovery_stable_url" {
    defaults = {
      name                = "accounts/00000000-0000-0000-0000-000000000000/stable-urls/pure-prod"
      url                 = "https://pure.azuredatabricks.net/?w=5555555555555555"
      stable_workspace_id = "5555555555555555"
    }
  }
  mock_resource "databricks_disaster_recovery_failover_group" {
    defaults = { name = "accounts/00000000-0000-0000-0000-000000000000/failover-groups/pure-prod" }
  }
  mock_resource "databricks_endpoint" {
    defaults = { endpoint_id = "e0000000-0000-0000-0000-000000000001", state = "APPROVED" }
  }
}

mock_provider "databricks" {
  alias = "workspace"
}

override_data {
  target = data.terraform_remote_state.account
  values = {
    outputs = {
      metastores = { "pure-westeurope" = "12345678-aaaa-bbbb-cccc-1234567890ab", "pure-northeurope" = "87654321-aaaa-bbbb-cccc-1234567890ab" }
      deployers = {
        account = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" }
        prod    = { id = "9000000000000004", application_id = "a0000000-0000-0000-0000-000000000004" }
        dr      = { id = "9000000000000005", application_id = "a0000000-0000-0000-0000-000000000005" }
      }
    }
  }
}

override_data {
  target = data.terraform_remote_state.cloud
  values = {
    outputs = {
      workspace_id            = "4444444444444444"
      workspace_url           = "https://adb-4444444444444444.14.azuredatabricks.net"
      metastore               = "pure-northeurope"
      metastore_auto_assigned = false
      location                = "northeurope"
      lake_url                = "abfss://lake@stpuredrlake.dfs.core.windows.net/"
      lake_id                 = "/subscriptions/44444444-4444-4444-4444-444444444444/resourceGroups/rg-pure-dr-platform/providers/Microsoft.Storage/storageAccounts/stpuredrlake"
      general_access_endpoint = { name = "pe-pure-dr-general-access" }
    }
  }
}

override_data {
  target = data.terraform_remote_state.dr_primary_cloud
  values = {
    outputs = {
      workspace_id = "3333333333333333"
      location     = "westeurope"
      lake_url     = "abfss://lake@stpureprodlake.dfs.core.windows.net/"
      lake_id      = "/subscriptions/33333333-3333-3333-3333-333333333333/resourceGroups/rg-pure-prod-platform/providers/Microsoft.Storage/storageAccounts/stpureprodlake"
    }
  }
}

override_data {
  target = data.terraform_remote_state.dr_primary_registration
  values = {
    outputs = { ncc_id = "ncc-prod" }
  }
}

run "secondary_environment" {
  command = apply
  assert {
    condition     = output.disaster_recovery.failover_group == "accounts/00000000-0000-0000-0000-000000000000/failover-groups/pure-prod"
    error_message = "failover group"
  }
  assert {
    condition = jsonencode(output.disaster_recovery.location_mappings) == jsonencode([{ name = "lake", uri_by_region = [
      { region = "westeurope", uri = "abfss://lake@stpureprodlake.dfs.core.windows.net/*" },
      { region = "northeurope", uri = "abfss://lake@stpuredrlake.dfs.core.windows.net/replica-prod/*" },
    ] }])
    error_message = "primary lake → dedicated prefix of the secondary lake: ${jsonencode(output.disaster_recovery.location_mappings)}"
  }
  assert {
    condition     = jsonencode(output.disaster_recovery.workspace_ids) == jsonencode(["3333333333333333", "4444444444444444"]) && jsonencode(output.disaster_recovery.catalogs) == jsonencode(["prod_sales", "prod_finance"])
    error_message = "workspace set primary + secondary, catalogs <primary>_<product>"
  }
  assert {
    condition     = output.disaster_recovery.stable_url.stable_workspace_id == "5555555555555555"
    error_message = "stable URL"
  }
  assert {
    condition     = jsonencode(sort(keys(module.serverless_network.private_endpoint_rules))) == jsonencode(["lake-blob", "lake-dfs", "primary-lake-blob", "primary-lake-dfs"])
    error_message = "secondary NCC: endpoints to both lakes"
  }
  assert {
    condition     = jsonencode(sort(keys(module.disaster_recovery[0].primary_ncc_rules))) == jsonencode(["secondary-lake-blob", "secondary-lake-dfs"])
    error_message = "primary NCC: endpoints to the secondary lake"
  }
  assert {
    condition     = output.general_access_endpoint_id == "e0000000-0000-0000-0000-000000000001"
    error_message = "General Access endpoint registered"
  }
}

run "same_region_rejected" {
  command = plan
  override_data {
    target = data.terraform_remote_state.dr_primary_cloud
    values = {
      outputs = {
        workspace_id = "3333333333333333"
        location     = "northeurope"
        lake_url     = "abfss://lake@stpureprodlake.dfs.core.windows.net/"
        lake_id      = "/subscriptions/33333333-3333-3333-3333-333333333333/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/stpureprodlake"
      }
    }
  }
  expect_failures = [output.disaster_recovery]
}

run "unknown_primary_rejected" {
  command = plan
  variables {
    environment = "dr"
    config_dir  = "tests/disaster-recovery-invalid"
  }
  expect_failures = [data.terraform_remote_state.dr_primary_cloud]
}

run "template_defaults_off" {
  command = apply
  variables {
    config_dir  = "../../../examples/azure"
    environment = "prod"
  }
  assert {
    condition     = output.disaster_recovery == null && output.general_access_endpoint_id == null && length(module.disaster_recovery) == 0
    error_message = "disaster recovery and General Access off in the template"
  }
}
