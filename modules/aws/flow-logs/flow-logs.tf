# VPC flow logs to CloudWatch Logs (log group + delivery role) or to an existing S3 bucket.
locals {
  cloudwatch = var.destination == "cloud-watch-logs"
}

data "aws_caller_identity" "current" {}

resource "aws_cloudwatch_log_group" "this" {
  count             = local.cloudwatch ? 1 : 0
  name              = "/aws/vpc/flow-logs/${var.name}"
  retention_in_days = var.retention_days
  tags              = var.tags
}

data "aws_iam_policy_document" "trust" {
  count = local.cloudwatch ? 1 : 0
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

data "aws_iam_policy_document" "delivery" {
  count = local.cloudwatch ? 1 : 0
  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogGroups", "logs:DescribeLogStreams"]
    resources = [aws_cloudwatch_log_group.this[0].arn, "${aws_cloudwatch_log_group.this[0].arn}:*"]
  }
}

resource "aws_iam_role" "this" {
  count                = local.cloudwatch ? 1 : 0
  name                 = "${var.name}-vpc-flow-logs"
  assume_role_policy   = data.aws_iam_policy_document.trust[0].json
  permissions_boundary = var.permissions_boundary
  tags                 = var.tags
}

resource "aws_iam_role_policy" "this" {
  count  = local.cloudwatch ? 1 : 0
  name   = "vpc-flow-logs"
  role   = aws_iam_role.this[0].id
  policy = data.aws_iam_policy_document.delivery[0].json
}

resource "aws_flow_log" "this" {
  vpc_id               = var.vpc_id
  traffic_type         = var.traffic_type
  log_destination_type = var.destination
  log_destination      = local.cloudwatch ? aws_cloudwatch_log_group.this[0].arn : var.s3_bucket_arn
  iam_role_arn         = local.cloudwatch ? aws_iam_role.this[0].arn : null
  tags                 = merge(var.tags, { Name = "flow-logs-${var.name}" })
}
