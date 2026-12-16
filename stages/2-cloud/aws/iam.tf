module "cross_account_role" {
  count                 = local.classic ? 1 : 0
  source                = "../../../modules/aws/iam-cross-account-role"
  name                  = local.cross_account_role_name
  databricks_account_id = local.account.databricks_account_id
  policy_type           = local.cross_account_policy
  aws_account_id        = local.general.aws_account_id
  region                = local.general.region
  vpc_id                = module.vpc[0].vpc_id
  security_group_id     = module.vpc[0].security_group_id
  permissions_boundary  = local.permissions_boundary
}

# Optional workspace catalog on the root bucket (registered with the storage configuration in 3-registration).
module "storage_role" {
  count                 = local.catalog_role ? 1 : 0
  source                = "../../../modules/aws/iam-storage-role"
  name                  = local.storage_role_name
  aws_account_id        = local.general.aws_account_id
  databricks_account_id = local.account.databricks_account_id
  bucket_name           = local.storage.root_bucket
  kms_key_arns          = local.cmk_storage ? [module.workspace_cmk[0].arn] : []
  permissions_boundary  = local.permissions_boundary
}
