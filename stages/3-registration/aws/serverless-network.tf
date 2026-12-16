# Serverless compute networking (account level): NCC (Public Preview on AWS) + S3 private endpoint to
# the lake, egress policy. Separate binding: the workspace module is not changed.
module "serverless_network" {
  source       = "../../../modules/databricks/serverless-network"
  providers    = { databricks = databricks.account }
  name         = "${local.account.customer}-${var.environment}"
  region       = local.cloud.region
  workspace_id = module.workspace.workspace_id
  ncc          = local.serverless.ncc
  private_endpoint_rules = local.serverless.private_endpoints ? {
    lake-s3 = { endpoint_service = "com.amazonaws.${local.cloud.region}.s3", resource_names = [local.cloud.lake_bucket] }
  } : {}
  network_policy_id = try(local.databricks.network_policy, null)
}
