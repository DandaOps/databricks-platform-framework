# Unity Catalog storage credential role (official pattern):
# the trust policy needs the storage credential's external_id, the credential only needs the role ARN by name.
data "databricks_aws_unity_catalog_assume_role_policy" "this" {
  aws_account_id = var.aws_account_id
  role_name      = var.name
  external_id    = var.external_id
}

data "databricks_aws_unity_catalog_policy" "this" {
  aws_account_id = var.aws_account_id
  bucket_name    = var.bucket_name
  role_name      = var.name
  kms_name       = var.kms_key_arn
}

resource "aws_iam_role" "this" {
  name                 = var.name
  assume_role_policy   = data.databricks_aws_unity_catalog_assume_role_policy.this.json
  permissions_boundary = var.permissions_boundary
  tags                 = var.tags
}

resource "aws_iam_role_policy" "this" {
  name   = "unity-catalog"
  role   = aws_iam_role.this.id
  policy = data.databricks_aws_unity_catalog_policy.this.json
}

# Optional: S3 object tagging (needed when AWS features such as GuardDuty Malware Protection tag objects,
# otherwise Databricks CopyObject can fail with AccessDenied). File-events SNS/SQS permissions are already
# part of the generated policy above.
data "aws_iam_policy_document" "object_tagging" {
  count = var.object_tagging ? 1 : 0
  statement {
    sid       = "ObjectTagging"
    actions   = ["s3:GetObjectTagging", "s3:PutObjectTagging"]
    resources = ["arn:aws:s3:::${var.bucket_name}/*"]
  }
}

resource "aws_iam_role_policy" "object_tagging" {
  count  = var.object_tagging ? 1 : 0
  name   = "unity-catalog-object-tagging"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.object_tagging[0].json
}

# Managed disaster recovery: the same role reads the partner environment's lake bucket (other region,
# other AWS account; its bucket and key policies allow this role), so Unity Catalog can copy replicated
# data server-side. Writes stay on the own bucket (policy above).
data "aws_iam_policy_document" "replication_source" {
  count = var.replication_source == null ? 0 : 1
  statement {
    sid       = "ReplicationSourceList"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = ["arn:aws:s3:::${var.replication_source.bucket_name}"]
  }
  statement {
    sid       = "ReplicationSourceRead"
    actions   = ["s3:GetObject", "s3:GetObjectVersion"]
    resources = ["arn:aws:s3:::${var.replication_source.bucket_name}/*"]
  }
  dynamic "statement" {
    for_each = var.replication_source.kms_key_arn == null ? [] : [1]
    content {
      sid       = "ReplicationSourceDecrypt"
      actions   = ["kms:Decrypt", "kms:DescribeKey"]
      resources = [var.replication_source.kms_key_arn]
    }
  }
}

resource "aws_iam_role_policy" "replication_source" {
  count  = var.replication_source == null ? 0 : 1
  name   = "unity-catalog-replication-source"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.replication_source[0].json
}
