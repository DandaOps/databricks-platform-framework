output "failover_group" {
  value = databricks_disaster_recovery_failover_group.this.name
}
output "location_mappings" {
  value = local.location_mappings
}
output "stable_url" {
  description = "url, stable_workspace_id (DAB / Terraform: account-level host + this workspace ID)."
  value = var.stable_url ? {
    name                = databricks_disaster_recovery_stable_url.this[0].name
    url                 = databricks_disaster_recovery_stable_url.this[0].url
    stable_workspace_id = databricks_disaster_recovery_stable_url.this[0].stable_workspace_id
  } : null
}
output "primary_ncc_rules" {
  value = { for k, r in databricks_mws_ncc_private_endpoint_rule.primary : k => r.rule_id }
}
output "catalogs" {
  value = [for c in try(databricks_disaster_recovery_failover_group.this.unity_catalog_assets.catalogs, []) : c.name]
}
output "workspace_ids" {
  value = databricks_disaster_recovery_failover_group.this.workspace_sets[0].workspace_ids
}
