# Serverless usage (budget) policy per bundles service principal: bundles-<product>-<env>, tags
# product/environment on all its serverless usage. A principal with exactly one policy gets it
# applied automatically, so bundles do not reference it. Open to every workspace (no binding).
resource "databricks_budget_policy" "bundles" {
  for_each    = var.bundles
  policy_name = "bundles-${each.key}"
  custom_tags = [
    { key = "product", value = each.value.product },
    { key = "environment", value = each.value.environment },
  ]
}

# Only this service principal may use the policy (authoritative for the policy's rule set).
resource "databricks_access_control_rule_set" "bundles_policy" {
  for_each = var.bundles
  name     = "accounts/${var.account_id}/budgetPolicies/${databricks_budget_policy.bundles[each.key].policy_id}/ruleSets/default"

  grant_rules {
    principals = ["servicePrincipals/${each.value.application_id}"]
    role       = "roles/budgetPolicy.user"
  }
}
