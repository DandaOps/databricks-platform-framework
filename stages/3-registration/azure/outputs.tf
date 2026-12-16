output "workspace_id" {
  value = local.cloud.workspace_id
}
output "workspace_url" {
  value = local.cloud.workspace_url
}
output "metastore_id" {
  value = module.registration.metastore_id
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
