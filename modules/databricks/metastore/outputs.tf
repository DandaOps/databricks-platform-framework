output "ids" {
  value = { for k, m in databricks_metastore.this : k => m.id }
}
output "delta_sharing_scopes" {
  value = { for k, m in databricks_metastore.this : k => m.delta_sharing_scope }
}
