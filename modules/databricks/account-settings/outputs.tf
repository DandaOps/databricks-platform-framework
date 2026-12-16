output "network_policies" {
  value = keys(databricks_account_network_policy.this)
}
output "legacy_features_disabled" {
  value = length(databricks_disable_legacy_features_setting.this) > 0
}
output "personal_compute" {
  value = try(databricks_account_setting_v2.personal_compute[0].personal_compute.value, null)
}
