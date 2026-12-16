output "federation_policies" {
  value = { for k, p in databricks_account_federation_policy.this : k => p.name }
}
output "apps" {
  description = "App name → OAuth client ID (public client, no secret)."
  value       = { for k, a in databricks_custom_app_integration.this : k => a.client_id }
}
