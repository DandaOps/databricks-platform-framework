# Serverless compute networking (account level): NCC + private endpoints to the lake, egress policy.
module "serverless_network" {
  source       = "../../../modules/databricks/serverless-network"
  providers    = { databricks = databricks.account }
  name         = "${local.account.customer}-${var.environment}"
  region       = local.cloud.location
  workspace_id = local.cloud.workspace_id
  ncc          = local.serverless.ncc
  # Approve both endpoints on the lake storage account afterwards (Networking → Private endpoint connections).
  private_endpoint_rules = merge(local.serverless.private_endpoints ? {
    lake-dfs  = { resource_id = local.cloud.lake_id, group_id = "dfs" }
    lake-blob = { resource_id = local.cloud.lake_id, group_id = "blob" }
    } : {}, local.dr_private_endpoints ? {
    # Disaster recovery: replication reads the primary lake (approve these on the primary lake).
    primary-lake-dfs  = { resource_id = local.dr_primary.lake_id, group_id = "dfs" }
    primary-lake-blob = { resource_id = local.dr_primary.lake_id, group_id = "blob" }
  } : {})
  network_policy_id = try(local.databricks.network_policy, null)
}
