output "secret_scopes" {
  value = keys(databricks_secret_scope.this)
}
output "secret_acls" {
  value = concat(keys(databricks_secret_acl.this), keys(databricks_secret_acl.products))
}
output "token_users" {
  value = var.token_users
}
