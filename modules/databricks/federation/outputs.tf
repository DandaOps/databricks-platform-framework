output "connections" {
  value = local.connection_names
}
output "foreign_catalogs" {
  value = { for k, c in databricks_catalog.foreign : k => c.name }
}
