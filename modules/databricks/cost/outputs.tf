output "budget_policy_ids" {
  value = { for k, p in databricks_budget_policy.bundles : k => p.policy_id }
}
output "budgets" {
  value = keys(databricks_budget.this)
}
output "budget_policies" {
  value = { for k, p in databricks_budget_policy.bundles : k => {
    name = p.policy_name
    tags = { for t in p.custom_tags : t.key => t.value }
  } }
}
output "budget_policy_rule_sets" {
  value = { for k, r in databricks_access_control_rule_set.bundles_policy : k => {
    name  = r.name
    rules = [for g in r.grant_rules : { role = g.role, principals = sort(tolist(g.principals)) }]
  } }
}
