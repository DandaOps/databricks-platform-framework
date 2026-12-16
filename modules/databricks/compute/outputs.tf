output "policy_ids" {
  value = { for k, p in databricks_cluster_policy.bundles : k => p.id }
}
output "policy_names" {
  value = { for k, p in databricks_cluster_policy.bundles : k => p.name }
}
output "interactive_policy_names" {
  value = { for k, p in databricks_cluster_policy.interactive : k => p.name }
}
output "instance_pool_ids" {
  value = { for k, p in databricks_instance_pool.this : k => p.id }
}
output "warehouse_ids" {
  value = { for k, w in databricks_sql_endpoint.this : k => w.id }
}
# Policy rules (definition, or overrides of the policy family), by policy name.
output "policy_rules" {
  value = merge(
    { for p, r in local.jobs_rules : "bundles-${p}" => r },
    { for p, r in local.interactive_rules : "interactive-${p}" => r },
  )
}
