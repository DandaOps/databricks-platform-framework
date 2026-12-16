output "catalogs" {
  value = { for k, c in databricks_catalog.shared : k => c.name }
}
