locals {
  env_dir      = "${var.config_dir}/environments/${var.environment}"
  account      = yamldecode(file("${var.config_dir}/account/account.yaml"))
  metastores   = try(yamldecode(file("${var.config_dir}/account/metastores.yaml")).metastores, {})
  databricks   = yamldecode(file("${local.env_dir}/databricks.yaml")) # stage-2 file, read-only here
  ids          = data.terraform_remote_state.account.outputs
  cloud        = data.terraform_remote_state.cloud.outputs
  metastore_id = local.ids.metastores[local.cloud.metastore]

  # Static (YAML) switches only: they drive count/for_each.
  metastore      = try(local.metastores[local.databricks.metastore], {})
  governance_env = try(local.metastore.governance_env, null) == var.environment
  # Sharing objects live in the governance environment only (metastore-wide names).
  deployer_features = [for f in try(local.metastore.deployer_features, []) : f if f != "sharing" || local.governance_env]
  serverless        = merge({ ncc = false, private_endpoints = false }, try(local.databricks.serverless, {}))
}
