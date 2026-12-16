module "unity_catalog" {
  source      = "../../../modules/databricks/unity-catalog"
  customer    = local.account.customer
  environment = var.environment
  lake_url    = local.lake_url
  # ARN built from the name: the role itself needs the credential's external_id (no cycle).
  aws_iam_role_arn           = "arn:aws:iam::${local.cloud.aws_account_id}:role/${local.uc_role_name}"
  credential_name_when_ready = module.uc_role.credential_name
  products = { for p, c in local.catalogs : p => {
    bundles_application_id  = local.bundles[p]
    reader_groups           = try(c.reader_groups, [])
    owner                   = try(c.owner, null)
    predictive_optimization = try(c.predictive_optimization, null)
    bindings                = { for ws, mode in try(c.bindings, {}) : tostring(ws) => mode }
  } }
  bundles_catalog_privileges = try(local.uc.bundles_privileges, null)
  reader_privileges          = try(local.uc.reader_privileges, null)
  browse_principals          = try(local.uc.browse_principals, null)
  lake_bindings              = [for ws in try(local.uc.lake_bindings, []) : tostring(ws)]
  file_events                = try(local.uc.file_events, false)
  depends_on                 = [module.workspace_access]
}

module "uc_role" {
  source                = "../../../modules/aws/iam-uc-role"
  name                  = local.uc_role_name
  aws_account_id        = local.cloud.aws_account_id
  bucket_name           = local.cloud.lake_bucket
  kms_key_arn           = local.cloud.kms_key_arn
  object_tagging        = try(local.uc.object_tagging, false)
  external_id           = module.unity_catalog.storage_credential_external_id
  ready_credential_name = module.unity_catalog.storage_credential_name
  permissions_boundary  = local.permissions_boundary
  # disaster-recovery.tf: read the partner lake (same role for both external locations).
  replication_source = local.dr_storage ? {
    bucket_name = local.dr.partner.lake_bucket
    kms_key_arn = try(local.dr.partner.kms_key_arn, null)
  } : null
}
