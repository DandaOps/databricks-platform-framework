output "domains" {
  value = merge(
    { for k, d in databricks_domain.top : k => d.name },
    { for k, d in databricks_domain.sub : k => d.name },
  )
}
