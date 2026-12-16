output "system_schema_grants" {
  value = keys(databricks_grant.system_schemas)
}
output "tag_policy_ids" {
  description = "Tag key → tag policy ID (rule set name accounts/<id>/tagPolicies/<tag policy ID>/ruleSets/default)."
  value       = { for k, t in databricks_tag_policy.this : k => t.id }
}
