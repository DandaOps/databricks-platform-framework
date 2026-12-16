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
  workspace_url = local.cloud.workspace_url
  lake_url      = local.cloud.lake_url

  catalogs = try(local.uc.catalogs, {})
  bundles  = { for p in keys(local.catalogs) : p => local.ids.bundles["${p}-${var.environment}"].application_id }

  # Metastore-wide objects (shares, recipients) belong to the governance environment only.
  metastore         = try(local.metastores[local.databricks.metastore], {})
  governance_env    = try(local.metastore.governance_env, null) == var.environment
  deployer_features = try(local.metastore.deployer_features, [])
  sharing           = local.governance_env ? try(local.uc.sharing, null) : null

  secret_scopes = { for k, s in try(local.security.secret_scopes, {}) : k => {
    key_vault_id  = try(s.key_vault, false) ? local.cloud.key_vault_id : null
    key_vault_uri = try(s.key_vault, false) ? local.cloud.key_vault_uri : null
    acls          = try(s.acls, {})
    products      = { for p in try(s.products, []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
  } }
}
