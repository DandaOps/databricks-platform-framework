# Workspace customer-managed key (docs: security/keys/configure-customer-managed-keys), registered in
# 3-registration. Managed services: notebooks, secrets, queries in the control plane. Storage: root bucket
# (DBFS) + cluster EBS volumes. Enterprise tier; irreversible once attached to the workspace.
data "aws_iam_policy_document" "workspace_cmk" {
  count = local.cmk ? 1 : 0
  # A key policy may only name principals that exist (the cross-account role is created in this stage).
  depends_on = [module.cross_account_role]

  dynamic "statement" {
    for_each = local.cmk_managed ? [1] : []
    content {
      sid       = "DatabricksManagedServices"
      actions   = ["kms:Encrypt", "kms:Decrypt"]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = ["arn:aws:iam::${local.databricks_aws_account}:root"]
      }
      condition {
        test     = "StringEquals"
        variable = "aws:PrincipalTag/DatabricksAccountId"
        values   = [local.account.databricks_account_id]
      }
    }
  }

  dynamic "statement" {
    for_each = local.cmk_storage ? [1] : []
    content {
      sid       = "DatabricksWorkspaceStorage"
      actions   = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = ["arn:aws:iam::${local.databricks_aws_account}:root"]
      }
      condition {
        test     = "StringEquals"
        variable = "aws:PrincipalTag/DatabricksAccountId"
        values   = [local.account.databricks_account_id]
      }
    }
  }

  # EBS volumes of classic clusters: the cross-account role, only through EC2 (ARN built from the name).
  dynamic "statement" {
    for_each = local.cmk_storage ? [1] : []
    content {
      sid       = "DatabricksEbsVolumes"
      actions   = ["kms:Decrypt", "kms:GenerateDataKey*", "kms:CreateGrant", "kms:DescribeKey"]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = ["arn:aws:iam::${local.general.aws_account_id}:role/${local.cross_account_role_name}"]
      }
      condition {
        test     = "ForAnyValue:StringLike"
        variable = "kms:ViaService"
        values   = ["ec2.*.amazonaws.com"]
      }
    }
  }
}

module "workspace_cmk" {
  count                  = local.cmk ? 1 : 0
  source                 = "../../../modules/aws/kms-key"
  alias                  = local.kms.workspace_cmk.alias
  description            = "Databricks workspace customer-managed key"
  additional_policy_json = data.aws_iam_policy_document.workspace_cmk[0].json
}
