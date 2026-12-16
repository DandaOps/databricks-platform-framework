output "region" {
  value = local.general.region
}
output "aws_account_id" {
  value = local.general.aws_account_id
}
output "workspace_name" {
  value = local.databricks.workspace_name
}
output "pricing_tier" {
  value = local.pricing_tier
  precondition {
    condition     = local.pricing_tier == "ENTERPRISE" || !(local.privatelink || local.cmk)
    error_message = "PrivateLink and workspace customer-managed keys need pricing_tier ENTERPRISE."
  }
}
output "compute_mode" {
  value = local.compute_mode
  precondition {
    condition     = contains(["CLASSIC", "SERVERLESS"], local.compute_mode)
    error_message = "databricks.yaml compute_mode must be CLASSIC or SERVERLESS."
  }
  precondition {
    condition     = local.classic || !(try(local.networking.privatelink.enabled, false) || local.cmk_storage || try(local.storage.workspace_catalog_role, false))
    error_message = "SERVERLESS workspaces have no compute plane VPC or root bucket: disable privatelink, workspace_cmk.storage and workspace_catalog_role."
  }
}
output "metastore" {
  value = local.databricks.metastore
}
output "cross_account_role_arn" {
  value = local.classic ? module.cross_account_role[0].arn : null
}
output "root_bucket" {
  value = local.classic ? module.root_bucket[0].bucket : null
}
output "storage_role_arn" { # workspace catalog storage configuration role
  value = local.catalog_role ? module.storage_role[0].arn : null
}
output "lake_bucket" {
  value = module.lake_bucket.bucket
}
output "lake_bucket_arn" {
  value = module.lake_bucket.arn
}
output "kms_key_arn" {
  value = local.kms_enabled ? module.kms[0].arn : null
}
output "workspace_cmk" {
  value = local.cmk ? { arn = module.workspace_cmk[0].arn, alias = module.workspace_cmk[0].alias } : null
}
output "vpc_id" {
  value = local.classic ? module.vpc[0].vpc_id : null
  # No-egress mode: without NAT, Databricks is reached only through PrivateLink and the AWS VPC endpoints.
  precondition {
    condition     = !local.classic || local.nat_gateway || (local.privatelink && local.vpc_endpoints)
    error_message = "nat_gateway: false needs privatelink.enabled and vpc_endpoints.enabled."
  }
}
output "subnet_ids" {
  value = local.classic ? module.vpc[0].private_subnet_ids : null
}
output "security_group_id" {
  value = local.classic ? module.vpc[0].security_group_id : null
}
output "privatelink_vpc_endpoints" { # AWS VPC endpoint IDs, registered in 3-registration
  value = local.privatelink ? { rest = module.privatelink[0].rest_vpc_endpoint_id, relay = module.privatelink[0].relay_vpc_endpoint_id } : null
  precondition {
    condition     = !local.privatelink || length(try(local.networking.privatelink.endpoint_subnets, [])) >= 1
    error_message = "privatelink.enabled needs privatelink.endpoint_subnets (dedicated subnets, one per AZ)."
  }
}
output "log_delivery" {
  value = local.log_delivery_enabled ? { role_arn = module.log_delivery[0].role_arn, bucket = module.log_delivery[0].bucket } : null
}
