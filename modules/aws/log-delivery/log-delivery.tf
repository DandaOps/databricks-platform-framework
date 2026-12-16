# AWS side of Databricks audit log delivery; registered in 3-registration (account API).
data "databricks_aws_assume_role_policy" "this" {
  external_id      = var.databricks_account_id
  for_log_delivery = true
}

data "databricks_aws_bucket_policy" "this" {
  bucket           = var.bucket_name
  full_access_role = aws_iam_role.this.arn
}

module "bucket" {
  source                  = "../s3-bucket"
  name                    = var.bucket_name
  attach_policy           = true
  policy_json             = data.databricks_aws_bucket_policy.this.json
  deny_insecure_transport = var.deny_insecure_transport
  access_logging          = var.access_logging
  tags                    = var.tags
}

resource "aws_iam_role" "this" {
  name                 = var.role_name
  assume_role_policy   = data.databricks_aws_assume_role_policy.this.json
  permissions_boundary = var.permissions_boundary
  tags                 = var.tags
}

# Role permissions from the log delivery docs (multipart uploads, object ACL).
data "aws_iam_policy_document" "delivery" {
  statement {
    actions   = ["s3:GetBucketLocation", "s3:ListBucket", "s3:ListBucketMultipartUploads"]
    resources = ["arn:aws:s3:::${var.bucket_name}"]
  }
  statement {
    actions = [
      "s3:PutObject", "s3:GetObject", "s3:DeleteObject", "s3:PutObjectAcl",
      "s3:AbortMultipartUpload", "s3:ListMultipartUploadParts",
    ]
    resources = ["arn:aws:s3:::${var.bucket_name}/*"]
  }
}

resource "aws_iam_role_policy" "delivery" {
  name   = "databricks-log-delivery"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.delivery.json
}
