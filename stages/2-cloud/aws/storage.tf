# Root bucket policy: Databricks access limited to this Databricks account (confused-deputy protection).
data "databricks_aws_bucket_policy" "root" {
  count                    = local.classic ? 1 : 0
  bucket                   = local.storage.root_bucket
  databricks_e2_account_id = local.account.databricks_account_id
}

# Workspace catalog on the root bucket: DBFS (Databricks principal) must not reach unity-catalog/.
data "aws_iam_policy_document" "root" {
  count                   = local.classic ? 1 : 0
  source_policy_documents = [data.databricks_aws_bucket_policy.root[0].json]
  dynamic "statement" {
    for_each = local.catalog_role ? [1] : []
    content {
      sid       = "PreventDbfsAccessToUnityCatalog"
      effect    = "Deny"
      actions   = ["s3:*"]
      resources = ["arn:aws:s3:::${local.storage.root_bucket}/unity-catalog/*"]
      principals {
        type        = "AWS"
        identifiers = ["arn:aws:iam::${local.databricks_aws_account}:root"]
      }
    }
  }
}

module "root_bucket" {
  count          = local.classic ? 1 : 0
  source         = "../../../modules/aws/s3-bucket"
  name           = local.storage.root_bucket
  versioning     = false
  attach_policy  = true
  policy_json    = data.aws_iam_policy_document.root[0].json
  access_logging = local.access_logs ? { target_bucket = module.access_logs_bucket[0].bucket } : null
}

module "lake_bucket" {
  source                             = "../../../modules/aws/s3-bucket"
  name                               = local.storage.lake_bucket
  kms_key_arn                        = local.kms_enabled ? module.kms[0].arn : null
  attach_policy                      = local.dr_storage # disaster-recovery.tf: partner role reads the lake
  policy_json                        = local.dr_storage ? data.aws_iam_policy_document.lake_dr[0].json : null
  deny_insecure_transport            = local.tls_only
  noncurrent_version_expiration_days = local.noncurrent_days
  access_logging                     = local.access_logs ? { target_bucket = module.access_logs_bucket[0].bucket } : null
}
