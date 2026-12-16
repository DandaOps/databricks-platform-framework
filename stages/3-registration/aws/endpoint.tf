# general-access.yaml (stage-2 file): register the General Access VPC endpoint from 2-cloud with the account.
locals {
  general_access     = try(yamldecode(file("${local.env_dir}/general-access.yaml")).general_access, {})
  general_access_reg = local.privatelink && try(local.general_access.enabled, false)
}

module "general_access_endpoint" {
  count               = local.general_access_reg ? 1 : 0
  source              = "../../../modules/databricks/endpoint"
  providers           = { databricks = databricks.account }
  account_id          = local.account.databricks_account_id
  name                = "${local.account.customer}-${var.environment}-general-access"
  region              = local.cloud.region
  aws_vpc_endpoint_id = local.cloud.general_access_endpoint.vpc_endpoint_id
}

output "general_access_endpoint_id" {
  value = local.general_access_reg ? module.general_access_endpoint[0].endpoint_id : null
}
