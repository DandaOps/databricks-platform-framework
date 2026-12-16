output "group_filters" {
  value = { for k, f in databricks_account_iam_identity_visibility_filter_v2.group : k => f.name }
}
