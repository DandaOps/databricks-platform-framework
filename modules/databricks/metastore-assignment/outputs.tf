output "metastore_id" {
  value = databricks_metastore_assignment.this.metastore_id
}
output "deployer_env_privileges" {
  value = local.deployer_env_privileges
}
