output "storage_credential_name" {
  value = databricks_storage_credential.lake.name
}
output "storage_credential_external_id" {
  value = try(databricks_storage_credential.lake.aws_iam_role[0].external_id, null)
}
output "catalogs" {
  value = { for k, c in databricks_catalog.product : k => c.name }
}
output "landing_volumes" {
  value = { for k, v in databricks_volume.landing : k => "/Volumes/${v.catalog_name}/${v.schema_name}/${v.name}/" }
}
output "external_location_name" {
  value = databricks_external_location.lake.name
}
output "bindings" {
  value = concat(keys(databricks_workspace_binding.catalogs), [for k in keys(databricks_workspace_binding.external_location) : "lake/${k}"])
}
output "file_events" {
  value = databricks_external_location.lake.enable_file_events == true
}
