module "kms" {
  count  = local.kms_enabled ? 1 : 0
  source = "../../../modules/aws/kms-key"
  alias  = local.kms.alias
  # disaster-recovery.tf: the partner environment's Unity Catalog role decrypts replicated reads.
  additional_policy_json = local.dr_storage ? data.aws_iam_policy_document.lake_key_dr[0].json : null
}
