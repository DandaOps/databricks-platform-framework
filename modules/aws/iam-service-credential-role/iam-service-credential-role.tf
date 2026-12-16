# Unity Catalog service credential role (same pattern as iam-uc-role): the trust policy needs the
# credential's external_id, the credential only needs the role ARN, built from the name.
data "databricks_aws_unity_catalog_assume_role_policy" "this" {
  aws_account_id = var.aws_account_id
  role_name      = var.name
  external_id    = var.external_id
}

resource "aws_iam_role" "this" {
  name                 = var.name
  assume_role_policy   = data.databricks_aws_unity_catalog_assume_role_policy.this.json
  permissions_boundary = var.permissions_boundary
  tags                 = var.tags
}

# Permissions on the target AWS services: managed policies and/or one inline policy.
resource "aws_iam_role_policy_attachment" "this" {
  for_each   = toset(var.policy_arns)
  role       = aws_iam_role.this.name
  policy_arn = each.key
}

resource "aws_iam_role_policy" "this" {
  count  = var.policy_json == null ? 0 : 1
  name   = "service-credential"
  role   = aws_iam_role.this.id
  policy = var.policy_json
}
