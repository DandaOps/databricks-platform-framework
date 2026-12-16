output "legacy_access_disabled" {
  value = length(databricks_disable_legacy_access_setting.this) > 0
}
output "compliance_security_profile" {
  value = length(databricks_compliance_security_profile_workspace_setting.this) > 0
}
output "default_catalog" {
  value = var.default_catalog
}
