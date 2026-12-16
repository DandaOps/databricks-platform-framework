locals {
  env_dir      = "${var.config_dir}/environments/${var.environment}"
  account      = yamldecode(file("${var.config_dir}/account/account.yaml"))
  ids          = data.terraform_remote_state.account.outputs
  cloud        = data.terraform_remote_state.cloud.outputs
  metastore_id = local.ids.metastores[local.cloud.metastore]

  # Stage-2 YAML of this environment (read-only here): optional resources are decided from these static
  # values, never from remote-state outputs (same flags as 2-cloud/aws/config.tf).
  general    = yamldecode(file("${local.env_dir}/general.yaml"))
  networking = yamldecode(file("${local.env_dir}/networking.yaml"))
  storage    = yamldecode(file("${local.env_dir}/storage.yaml"))
  kms        = yamldecode(file("${local.env_dir}/kms.yaml"))
  monitoring = yamldecode(file("${local.env_dir}/monitoring.yaml"))
  databricks = yamldecode(file("${local.env_dir}/databricks.yaml"))

  compute_mode         = upper(try(local.databricks.compute_mode, "CLASSIC"))
  classic              = local.compute_mode == "CLASSIC"
  log_delivery_enabled = try(local.monitoring.log_delivery.enabled, false)
  privatelink          = local.classic && try(local.networking.privatelink.enabled, false)
  catalog_role         = local.classic && try(local.storage.workspace_catalog_role, false)
  cmk                  = try(local.kms.workspace_cmk.enabled, false)

  metastores = try(yamldecode(file("${var.config_dir}/account/metastores.yaml")).metastores, {})
  # Static (YAML) switches only: they drive count/for_each.
  metastore      = try(local.metastores[local.databricks.metastore], {})
  governance_env = try(local.metastore.governance_env, null) == var.environment
  # Sharing objects live in the governance environment only (metastore-wide names).
  deployer_features = [for f in try(local.metastore.deployer_features, []) : f if f != "sharing" || local.governance_env]
  serverless        = merge({ ncc = false, private_endpoints = false }, try(local.databricks.serverless, {}))
}
