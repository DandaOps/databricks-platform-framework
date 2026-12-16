module "workspace" {
  source                = "../../../modules/aws/databricks-workspace"
  providers             = { databricks = databricks.account }
  databricks_account_id = local.account.databricks_account_id
  workspace_name        = local.cloud.workspace_name
  region                = local.cloud.region
  pricing_tier          = local.cloud.pricing_tier
  compute_mode          = local.compute_mode
  custom_tags           = try(local.general.tags, {})

  # CLASSIC only (2-cloud outputs null for SERVERLESS)
  cross_account_role_arn = local.classic ? local.cloud.cross_account_role_arn : null
  root_bucket            = local.classic ? local.cloud.root_bucket : null
  storage_role_arn       = local.catalog_role ? local.cloud.storage_role_arn : null
  vpc_id                 = local.classic ? local.cloud.vpc_id : null
  subnet_ids             = local.classic ? local.cloud.subnet_ids : null
  security_group_id      = local.classic ? local.cloud.security_group_id : null

  privatelink = local.privatelink ? {
    rest_vpc_endpoint_id  = local.cloud.privatelink_vpc_endpoints.rest
    relay_vpc_endpoint_id = local.cloud.privatelink_vpc_endpoints.relay
    public_access_enabled = try(local.networking.privatelink.public_access, true)
    front_end             = try(local.networking.privatelink.front_end, false)
  } : null

  customer_managed_key = local.cmk ? {
    key_arn          = local.cloud.workspace_cmk.arn
    key_alias        = local.cloud.workspace_cmk.alias
    managed_services = try(local.kms.workspace_cmk.managed_services, true)
    storage          = local.classic && try(local.kms.workspace_cmk.storage, true)
  } : null

  log_delivery = local.log_delivery_enabled ? local.cloud.log_delivery : null
}
