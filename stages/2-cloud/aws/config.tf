locals {
  env_dir    = "${var.config_dir}/environments/${var.environment}"
  account    = yamldecode(file("${var.config_dir}/account/account.yaml"))
  general    = yamldecode(file("${local.env_dir}/general.yaml"))
  networking = yamldecode(file("${local.env_dir}/networking.yaml"))
  storage    = yamldecode(file("${local.env_dir}/storage.yaml"))
  kms        = yamldecode(file("${local.env_dir}/kms.yaml"))
  monitoring = yamldecode(file("${local.env_dir}/monitoring.yaml"))
  databricks = yamldecode(file("${local.env_dir}/databricks.yaml"))

  name = "${local.account.customer}-${var.environment}"
  tags = try(local.general.tags, {})

  # Every count below depends on these static YAML values only (3-registration derives the same flags).
  compute_mode         = upper(try(local.databricks.compute_mode, "CLASSIC"))
  classic              = local.compute_mode == "CLASSIC" # SERVERLESS: no VPC, cross-account role, root bucket
  pricing_tier         = try(local.databricks.pricing_tier, "ENTERPRISE")
  kms_enabled          = try(local.kms.enabled, false)
  vpc_endpoints        = local.classic && try(local.networking.vpc_endpoints.enabled, true)
  nat_gateway          = try(local.networking.nat_gateway, true)
  log_delivery_enabled = try(local.monitoring.log_delivery.enabled, false)
  privatelink          = local.classic && try(local.networking.privatelink.enabled, false)
  flow_logs            = local.classic && try(local.networking.flow_logs.enabled, false)
  cross_account_policy = try(local.networking.cross_account_policy, "restricted")

  cmk             = try(local.kms.workspace_cmk.enabled, false)
  cmk_managed     = local.cmk && try(local.kms.workspace_cmk.managed_services, true)
  cmk_storage     = local.cmk && try(local.kms.workspace_cmk.storage, true) # root bucket + EBS (classic only)
  catalog_role    = local.classic && try(local.storage.workspace_catalog_role, false)
  tls_only        = try(local.storage.deny_insecure_transport, true)
  access_logs     = try(local.storage.access_logs.enabled, false)
  noncurrent_days = try(local.storage.noncurrent_version_expiration_days, null)

  # Names known before apply (policies reference them without a dependency cycle).
  cross_account_role_name = "${local.name}-databricks-cross-account"
  storage_role_name       = "${local.name}-databricks-storage"
  databricks_aws_account  = "414351767826" # Databricks control plane (commercial AWS; GovCloud differs)
  # Every IAM role of this stage is named <customer>-<env>-* and carries the boundary created by the bootstrap
  # (stages/aws/env-account); deployer-<env> may only create/alter roles with exactly this boundary.
  permissions_boundary = "arn:aws:iam::${local.general.aws_account_id}:policy/${local.account.customer}-deployer-${var.environment}-boundary"
}

data "aws_caller_identity" "current" {}

check "aws_account" {
  assert {
    condition     = data.aws_caller_identity.current.account_id == local.general.aws_account_id
    error_message = "Credentials are for AWS account ${data.aws_caller_identity.current.account_id}, environments/${var.environment}/general.yaml expects ${local.general.aws_account_id}."
  }
}
