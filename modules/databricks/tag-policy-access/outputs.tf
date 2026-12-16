output "rule_sets" {
  value = { for k, r in databricks_access_control_rule_set.tag_policy : k => r.name }
}
