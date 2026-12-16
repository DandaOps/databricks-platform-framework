output "groups" {
  value = module.identity.groups
}
output "metastores" {
  value = module.metastore.ids
}
output "deployers" {
  value = module.identity.deployers
}
output "bundles" {
  value = module.identity.bundles
}
output "service_principals" {
  value = module.identity.service_principals
}
output "budget_policies" {
  value = module.cost.budget_policy_ids
}
output "network_policies" {
  value = module.account_settings.network_policies
}
output "federation_policies" {
  value = module.oauth.federation_policies
}
output "oauth_apps" {
  value = module.oauth.apps
}
output "visibility_filters" {
  value = module.identity_visibility.group_filters
}
