# disaster-recovery.yaml (stage-2 file): managed disaster recovery. The secondary environment is a normal
# environment in another region (own workspace, lake, metastore); its stage 3 creates the stable URL and
# the failover group from both environments' state. Gated feature: Databricks enables it for the account,
# and the Mission Critical add-on must be on for both workspaces (account console → Workspaces → Add-ons).
locals {
  dr = merge(
    { enabled = false, primary = null, replicate_workspace_assets = true, stable_url = true, catalogs = [], serverless_private_endpoints = false },
    try(yamldecode(file("${local.env_dir}/disaster-recovery.yaml")).disaster_recovery, {}),
  )
  dr_secondary         = local.dr.enabled && local.dr.primary != null
  dr_private_endpoints = local.dr_secondary && local.dr.serverless_private_endpoints
  dr_primary           = one(data.terraform_remote_state.dr_primary_cloud[*].outputs)
}

data "terraform_remote_state" "dr_primary_cloud" { # 2-cloud outputs of the primary environment
  count   = local.dr_secondary ? 1 : 0
  backend = "azurerm"
  config = {
    storage_account_name = local.account.state_storage_account
    container_name       = local.dr.primary
    key                  = "2-cloud.tfstate"
    use_azuread_auth     = true
    use_oidc             = true
  }
  lifecycle {
    precondition {
      condition     = local.dr.primary != var.environment && contains(keys(local.ids.deployers), local.dr.primary) && local.dr.primary != "account"
      error_message = "disaster_recovery.primary must be another environment of identity.yaml deployers."
    }
  }
}

data "terraform_remote_state" "dr_primary_registration" { # 3-registration outputs of the primary (NCC)
  count   = local.dr_private_endpoints ? 1 : 0
  backend = "azurerm"
  config = {
    storage_account_name = local.account.state_storage_account
    container_name       = "account"
    key                  = "3-registration/${local.dr.primary}.tfstate"
    use_azuread_auth     = true
    use_oidc             = true
  }
  lifecycle {
    precondition {
      condition     = local.serverless.ncc && local.serverless.private_endpoints
      error_message = "disaster_recovery.serverless_private_endpoints needs databricks.yaml serverless.ncc and serverless.private_endpoints in both environments."
    }
  }
}

module "disaster_recovery" {
  count                      = local.dr_secondary ? 1 : 0
  source                     = "../../../modules/databricks/disaster-recovery"
  providers                  = { databricks = databricks.account }
  account_id                 = local.account.databricks_account_id
  name                       = "${local.account.customer}-${local.dr.primary}"
  workspace_set              = local.dr.primary
  primary                    = { region = local.dr_primary.location, workspace_id = local.dr_primary.workspace_id, lake_url = local.dr_primary.lake_url }
  secondary                  = { region = local.cloud.location, workspace_id = local.cloud.workspace_id, lake_url = local.cloud.lake_url }
  replicate_workspace_assets = local.dr.replicate_workspace_assets
  stable_url                 = local.dr.stable_url
  catalogs                   = [for p in local.dr.catalogs : "${local.dr.primary}_${p}"]
  replica_prefix             = coalesce(try(local.dr.replica_prefix, null), "replica-${local.dr.primary}/")
  # Primary NCC → this lake (dfs + blob); this NCC → primary lake is in serverless-network.tf.
  primary_ncc_id = local.dr_private_endpoints ? data.terraform_remote_state.dr_primary_registration[0].outputs.ncc_id : null
  primary_ncc_rules = local.dr_private_endpoints ? {
    "secondary-lake-dfs"  = { resource_id = local.cloud.lake_id, group_id = "dfs" }
    "secondary-lake-blob" = { resource_id = local.cloud.lake_id, group_id = "blob" }
  } : {}
  depends_on = [module.registration]
}

output "disaster_recovery" {
  description = "Failover group, storage mappings and stable URL (CI: account-level host + stable_workspace_id)."
  value = local.dr_secondary ? {
    failover_group    = module.disaster_recovery[0].failover_group
    workspace_ids     = module.disaster_recovery[0].workspace_ids
    catalogs          = module.disaster_recovery[0].catalogs
    location_mappings = module.disaster_recovery[0].location_mappings
    stable_url        = module.disaster_recovery[0].stable_url
  } : null
  precondition {
    condition     = !local.dr_secondary || try(local.dr_primary.location, local.cloud.location) != local.cloud.location
    error_message = "The disaster-recovery environment must be in another region than its primary."
  }
}
