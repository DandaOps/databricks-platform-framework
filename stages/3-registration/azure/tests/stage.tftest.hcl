variables {
  config_dir = "../../../examples/azure"
}

mock_provider "databricks" {
  alias = "account"
}

mock_provider "databricks" {
  alias = "workspace"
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

run "prod_explicit_assignment" {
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
      }
    }
  }
  assert {
    condition     = module.registration.metastore_id == "12345678-aaaa-bbbb-cccc-1234567890ab"
    error_message = "metastore"
  }
}

run "dev_auto_assigned_is_imported" {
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
        metastore_auto_assigned = true
        location                = "westeurope"
      }
    }
  }
  # mock providers cannot import: provide the imported object
  override_resource {
    target = module.registration.databricks_metastore_assignment.this
    values = { id = "1111111111111111|12345678-aaaa-bbbb-cccc-1234567890ab", metastore_id = "12345678-aaaa-bbbb-cccc-1234567890ab", workspace_id = 1111111111111111 }
  }
  assert {
    condition     = output.workspace_id == "1111111111111111"
    error_message = "dev"
  }
}
