# Every account-level option switched on (fixture tests/all-options).
variables {
  config_dir = "tests/all-options"
}

mock_provider "databricks" {
  mock_data "databricks_service_principal" {
    defaults = { id = "5581763342009999", application_id = "a0000000-0000-0000-0000-000000000001" }
  }
  mock_resource "databricks_budget_policy" {
    defaults = { policy_id = "bp-0000" }
  }
}

run "all_account_options" {
  command = apply

  assert {
    condition     = jsonencode(sort(keys(output.budget_policies))) == jsonencode(["sales-dev", "sales-prod", "sales-test"])
    error_message = "one usage policy per bundles SP"
  }
  assert {
    condition     = module.cost.budget_policies["sales-prod"].name == "bundles-sales-prod"
    error_message = "usage policy name contract bundles-<product>-<env>"
  }
  assert {
    condition     = module.cost.budget_policies["sales-prod"].tags == { product = "sales", environment = "prod" }
    error_message = "usage policy tags"
  }
  assert {
    condition     = module.cost.budget_policy_rule_sets["sales-dev"].name == "accounts/00000000-0000-0000-0000-000000000000/budgetPolicies/bp-0000/ruleSets/default"
    error_message = "rule set name"
  }
  assert {
    condition     = jsonencode(module.cost.budget_policy_rule_sets["sales-dev"].rules) == jsonencode([{ role = "roles/budgetPolicy.user", principals = ["servicePrincipals/a0000000-0000-0000-0000-000000000001"] }])
    error_message = "budgetPolicy.user for the bundles SP only"
  }
  assert {
    condition     = module.cost.budgets == ["sales-monthly"]
    error_message = "budget"
  }
  assert {
    condition     = module.account_settings.legacy_features_disabled
    error_message = "legacy features disabled for new workspaces"
  }
  assert {
    condition     = module.account_settings.personal_compute == "DELEGATE"
    error_message = "personal compute"
  }
  assert {
    condition     = jsonencode(sort(output.network_policies)) == jsonencode(["open", "restricted"])
    error_message = "network policies"
  }
  assert {
    condition     = one(values(module.metastore.delta_sharing_scopes)) == "INTERNAL_AND_EXTERNAL"
    error_message = "metastore delta sharing"
  }
}

run "defaults_unchanged" {
  command = apply
  variables {
    config_dir = "tests/multi-region"
  }
  assert {
    condition     = !module.account_settings.legacy_features_disabled && module.account_settings.personal_compute == null
    error_message = "account settings untouched by default"
  }
  assert {
    condition     = length(output.budget_policies) == 3 && length(module.cost.budgets) == 0 && length(output.network_policies) == 0
    error_message = "usage policies on by default, nothing else"
  }
  assert {
    condition     = alltrue([for s in values(module.metastore.delta_sharing_scopes) : s == null])
    error_message = "delta sharing unchanged by default"
  }
}
