variables {
  config_dir = "../../../examples/azure"
}

mock_provider "databricks" {
  mock_data "databricks_service_principal" {
    defaults = { id = "5581763342009999", application_id = "a0000000-0000-0000-0000-000000000001" }
  }
}

run "account" {
  command = apply

  assert {
    condition     = length(module.identity.groups) == 4
    error_message = "3 groups + metastore-admins"
  }
  assert {
    condition     = length(output.metastores) == 1
    error_message = "one metastore per region"
  }
  assert {
    condition     = jsonencode(sort(keys(output.bundles))) == jsonencode(["sales-dev", "sales-prod", "sales-test"])
    error_message = "bundles lookups: ${jsonencode(keys(output.bundles))}"
  }
  assert {
    condition     = jsonencode(sort(keys(output.deployers))) == jsonencode(["account", "dev", "prod", "test"])
    error_message = "deployer lookups"
  }
}

run "two_regions_and_integration_principal" {
  command = apply
  variables {
    config_dir = "tests/multi-region"
  }
  assert {
    condition     = length(output.metastores) == 2
    error_message = "one metastore per region"
  }
  assert {
    condition     = jsonencode(sort(keys(module.metastore.ids))) == jsonencode(sort(keys(output.metastores)))
    error_message = "metastore IDs keyed by metastores.yaml names"
  }
  assert {
    condition     = length(output.service_principals) == 1
    error_message = "extra integration service principal"
  }
  assert {
    condition     = length(module.identity.groups) == 4
    error_message = "groups unchanged"
  }
}
