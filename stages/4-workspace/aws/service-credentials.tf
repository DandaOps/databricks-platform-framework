# Unity Catalog service credentials: one IAM role <customer>-<env>-svc-<name> each (ARN by name, trust
# on the credential's external_id), permissions from aws_policy_arns. ACCESS for the listed products.
module "service_credentials" {
  source = "../../../modules/databricks/service-credentials"
  prefix = "${local.account.customer}-${var.environment}"
  credentials = { for k, s in try(local.uc.service_credentials, {}) : k => {
    aws_iam_role_arn = "arn:aws:iam::${local.cloud.aws_account_id}:role/${local.account.customer}-${var.environment}-svc-${k}"
    comment          = try(s.comment, null)
    products         = { for p in try(s.products, []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
  } }
  depends_on = [module.workspace_access]
}

module "service_credential_roles" {
  source               = "../../../modules/aws/iam-service-credential-role"
  for_each             = try(local.uc.service_credentials, {})
  name                 = "${local.account.customer}-${var.environment}-svc-${each.key}"
  aws_account_id       = local.cloud.aws_account_id
  external_id          = module.service_credentials.external_ids[each.key]
  policy_arns          = try(each.value.aws_policy_arns, [])
  permissions_boundary = local.permissions_boundary
}
