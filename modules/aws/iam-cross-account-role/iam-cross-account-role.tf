# Policies are generated client-side by the Databricks provider (no API call).
data "databricks_aws_assume_role_policy" "this" {
  external_id = var.databricks_account_id
}

# customer: customer-managed VPC; restricted: additionally scoped to this account, region, VPC and SG.
data "databricks_aws_crossaccount_policy" "this" {
  policy_type       = var.policy_type
  aws_account_id    = var.policy_type == "restricted" ? var.aws_account_id : null
  region            = var.policy_type == "restricted" ? var.region : null
  vpc_id            = var.policy_type == "restricted" ? var.vpc_id : null
  security_group_id = var.policy_type == "restricted" ? var.security_group_id : null
}

resource "aws_iam_role" "this" {
  name                 = var.name
  assume_role_policy   = data.databricks_aws_assume_role_policy.this.json
  permissions_boundary = var.permissions_boundary
  tags                 = var.tags
}

resource "aws_iam_role_policy" "this" {
  name   = "databricks-cross-account"
  role   = aws_iam_role.this.id
  policy = data.databricks_aws_crossaccount_policy.this.json
}
