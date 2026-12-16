# identity.yaml OAuth and identity options ON (fixture tests/oauth): account federation policies,
# public custom OAuth apps, group visibility filters.
variables {
  config_dir = "tests/oauth"
}

mock_provider "databricks" {
  mock_data "databricks_service_principal" {
    defaults = { id = "5581763342009999", application_id = "a0000000-0000-0000-0000-000000000001" }
  }
  mock_resource "databricks_budget_policy" {
    defaults = { policy_id = "bp-0000" }
  }
  mock_resource "databricks_custom_app_integration" {
    defaults = { client_id = "c0000000-0000-0000-0000-000000000001" }
  }
}

run "oauth_and_visibility" {
  command = apply

  assert {
    condition     = jsonencode(sort(keys(output.federation_policies))) == jsonencode(["ci-idp", "corporate-idp"])
    error_message = "federation policies"
  }
  assert {
    condition     = output.oauth_apps == { tableau = "c0000000-0000-0000-0000-000000000001", dbt-local = "c0000000-0000-0000-0000-000000000001" }
    error_message = "public OAuth apps (client ID only, no secret)"
  }
  assert {
    condition     = jsonencode(sort(keys(output.visibility_filters))) == jsonencode(["data-prefix", "finance", "platform-groups"])
    error_message = "group visibility filters"
  }
}

run "defaults_unchanged" {
  command = apply
  variables {
    config_dir = "tests/multi-region"
  }
  assert {
    condition     = length(output.federation_policies) == 0 && length(output.oauth_apps) == 0 && length(output.visibility_filters) == 0
    error_message = "OAuth / visibility options off by default"
  }
}
