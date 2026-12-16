# disaster-recovery.yaml (optional): managed disaster recovery, cross-account storage of the pair. Unity
# Catalog copies replicated data server-side only when, in each metastore, the external locations of both
# lake buckets use the same IAM role: the partner environment's <customer>-<partner>-unity-catalog role
# (created in its 4-workspace) reads this lake bucket and its KMS key. The partner account root is the
# principal, narrowed to that role ARN, so the policies do not depend on the role existing yet.
locals {
  dr = merge(
    { enabled = false, partner = null },
    try(yamldecode(file("${local.env_dir}/disaster-recovery.yaml")).disaster_recovery, {}),
  )
  dr_storage = local.dr.enabled && try(local.dr.partner.environment, null) != null
  dr_partner_role_arn = local.dr_storage ? (
    "arn:aws:iam::${local.dr.partner.aws_account_id}:role/${local.account.customer}-${local.dr.partner.environment}-unity-catalog"
  ) : null
}

data "aws_iam_policy_document" "lake_dr" {
  count = local.dr_storage ? 1 : 0
  statement {
    sid       = "DisasterRecoveryPartnerList"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = ["arn:aws:s3:::${local.storage.lake_bucket}"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.dr.partner.aws_account_id}:root"]
    }
    condition {
      test     = "ArnEquals"
      variable = "aws:PrincipalArn"
      values   = [local.dr_partner_role_arn]
    }
  }
  statement {
    sid       = "DisasterRecoveryPartnerRead"
    actions   = ["s3:GetObject", "s3:GetObjectVersion"]
    resources = ["arn:aws:s3:::${local.storage.lake_bucket}/*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.dr.partner.aws_account_id}:root"]
    }
    condition {
      test     = "ArnEquals"
      variable = "aws:PrincipalArn"
      values   = [local.dr_partner_role_arn]
    }
  }
  lifecycle {
    precondition {
      condition = (
        can(regex("^[0-9]{12}$", tostring(try(local.dr.partner.aws_account_id, "")))) &&
        local.dr.partner.environment != var.environment && try(local.dr.partner.lake_bucket, null) != null
      )
      error_message = "disaster_recovery.partner needs environment (another one), aws_account_id (12 digits) and lake_bucket."
    }
  }
}

# Lake key (kms.yaml enabled): the partner role decrypts objects it reads.
data "aws_iam_policy_document" "lake_key_dr" {
  count = local.dr_storage && local.kms_enabled ? 1 : 0
  statement {
    sid       = "DisasterRecoveryPartnerDecrypt"
    actions   = ["kms:Decrypt", "kms:DescribeKey"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.dr.partner.aws_account_id}:root"]
    }
    condition {
      test     = "ArnEquals"
      variable = "aws:PrincipalArn"
      values   = [local.dr_partner_role_arn]
    }
  }
}

output "disaster_recovery_partner_role_arn" {
  description = "Role of the partner environment allowed to read this lake (null = DR storage off)."
  value       = local.dr_partner_role_arn
}
