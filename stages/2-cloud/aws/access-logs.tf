# Optional S3 server access logs for the root, lake and audit-log buckets (SSE-S3: KMS targets are not supported).
data "aws_iam_policy_document" "access_logs" {
  count = local.access_logs ? 1 : 0
  statement {
    sid       = "S3ServerAccessLogsPolicy"
    actions   = ["s3:PutObject"]
    resources = ["arn:aws:s3:::${local.storage.access_logs.bucket}/*"]
    principals {
      type        = "Service"
      identifiers = ["logging.s3.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.general.aws_account_id]
    }
  }
}

module "access_logs_bucket" {
  count         = local.access_logs ? 1 : 0
  source        = "../../../modules/aws/s3-bucket"
  name          = local.storage.access_logs.bucket
  versioning    = false
  attach_policy = true
  policy_json   = data.aws_iam_policy_document.access_logs[0].json
}
