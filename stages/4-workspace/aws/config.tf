locals {
  env_dir  = "${var.config_dir}/environments/${var.environment}"
  account  = yamldecode(file("${var.config_dir}/account/account.yaml"))
  uc       = yamldecode(file("${local.env_dir}/unity-catalog.yaml"))
  compute  = yamldecode(file("${local.env_dir}/compute.yaml"))
  security = yamldecode(file("${local.env_dir}/security.yaml"))
  # Read-only: metastore name / workspace name (stage-2 file) and metastore governance settings (stage 1).
  databricks = yamldecode(file("${local.env_dir}/databricks.yaml"))
  metastores = try(yamldecode(file("${var.config_dir}/account/metastores.yaml")).metastores, {})

  ids           = data.terraform_remote_state.account.outputs
  cloud         = data.terraform_remote_state.cloud.outputs
  workspace_url = data.terraform_remote_state.registration.outputs.workspace_url
  lake_url      = "s3://${local.cloud.lake_bucket}/"
  uc_role_name  = "${local.account.customer}-${var.environment}-unity-catalog"
  # IAM roles of this stage: <customer>-<env>-* with the bootstrap boundary (see stages/aws/env-account).
  permissions_boundary = "arn:aws:iam::${local.cloud.aws_account_id}:policy/${local.account.customer}-deployer-${var.environment}-boundary"
  general              = yamldecode(file("${local.env_dir}/general.yaml")) # stage-2 file: provider default_tags

  catalogs = try(local.uc.catalogs, {})
  bundles  = { for p in keys(local.catalogs) : p => local.ids.bundles["${p}-${var.environment}"].application_id }

  # Metastore-wide objects (shares, recipients) belong to the governance environment only.
  metastore         = try(local.metastores[local.databricks.metastore], {})
  governance_env    = try(local.metastore.governance_env, null) == var.environment
  deployer_features = try(local.metastore.deployer_features, [])
  sharing           = local.governance_env ? try(local.uc.sharing, null) : null

  secret_scopes = { for k, s in try(local.security.secret_scopes, {}) : k => {
    acls     = try(s.acls, {})
    products = { for p in try(s.products, []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
  } }
}
