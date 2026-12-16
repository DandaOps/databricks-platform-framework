output "workspace_id" {
  value = module.workspace.workspace_id
}
output "workspace_url" {
  value = module.workspace.workspace_url
}
output "metastore_id" {
  value = module.registration.metastore_id
}
output "region" { # for account-level resources of this workspace (e.g. network connectivity configs)
  value = local.cloud.region
}
output "compute_mode" {
  value = local.compute_mode
}
output "network_id" {
  value = module.workspace.network_id
}
output "private_access_settings_id" {
  value = module.workspace.private_access_settings_id
}
output "deployer_env_privileges" {
  value = module.registration.deployer_env_privileges
}
output "ncc_id" {
  value = module.serverless_network.ncc_id
}
output "governance" {
  value = local.governance_env
}
