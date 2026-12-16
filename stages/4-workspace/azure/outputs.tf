output "catalogs" {
  value = module.unity_catalog.catalogs
}
output "landing_volumes" {
  value = module.unity_catalog.landing_volumes
}
output "cluster_policies" {
  value = module.compute.policy_names
}
output "warehouse_ids" {
  value = module.compute.warehouse_ids
}
output "interactive_policies" {
  value = module.compute.interactive_policy_names
}
output "instance_pools" {
  value = module.compute.instance_pool_ids
}
output "notification_destinations" {
  value = module.notifications.ids
}
output "service_credentials" {
  value = module.service_credentials.names
}
output "foreign_catalogs" {
  value = module.federation.foreign_catalogs
}
output "shares" {
  value = module.sharing.shares
}
output "uc_governance" {
  value = module.uc_governance
}
output "domains" {
  value = module.domains.domains
}
output "received_share_catalogs" {
  value = module.received_shares.catalogs
}

output "base_environments" {
  description = "Base environment ID -> name for DAB jobs: workspace-base-environments/<id>."
  value       = module.ws_compute.base_environments
}
