# disaster-recovery.yaml (stage-2 file): managed disaster recovery. The secondary environment is a normal
# environment in another region (own workspace, lake bucket, metastore); its stage 3 creates the stable URL
# and the failover group from both environments' state. Gated feature: Databricks enables it for the
# account, and the Mission Critical add-on must be on for both workspaces (account console → Workspaces →
# Add-ons). Replication over PrivateLink is not supported by default on AWS (ask the account team).
locals {
  dr = merge(
    { enabled = false, primary = null, replicate_workspace_assets = true, stable_url = true, catalogs = [] },
    try(yamldecode(file("${local.env_dir}/disaster-recovery.yaml")).disaster_recovery, {}),
  )
  dr_secondary    = local.dr.enabled && local.dr.primary != null
  dr_primary      = one(data.terraform_remote_state.dr_primary_registration[*].outputs)
  dr_primary_lake = one(data.terraform_remote_state.dr_primary_cloud[*].outputs.lake_bucket)
}

data "terraform_remote_state" "dr_primary_registration" { # 3-registration outputs of the primary (workspace)
  count   = local.dr_secondary ? 1 : 0
  backend = "s3"
  config = {
    bucket = local.account.state_bucket
    region = local.account.region
    key    = "account/3-registration/${local.dr.primary}.tfstate"
  }
  lifecycle {
    precondition {
      condition     = local.dr.primary != var.environment && contains(keys(local.ids.deployers), local.dr.primary) && local.dr.primary != "account"
      error_message = "disaster_recovery.primary must be another environment of identity.yaml deployers."
    }
  }
}

data "terraform_remote_state" "dr_primary_cloud" { # 2-cloud outputs of the primary (lake bucket)
  count   = local.dr_secondary ? 1 : 0
  backend = "s3"
  config = {
    bucket = local.account.state_bucket
    region = local.account.region
    key    = "${local.dr.primary}/2-cloud.tfstate"
  }
  lifecycle {
    precondition {
      condition     = local.dr.primary != var.environment && contains(keys(local.ids.deployers), local.dr.primary) && local.dr.primary != "account"
      error_message = "disaster_recovery.primary must be another environment of identity.yaml deployers."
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
  primary                    = { region = local.dr_primary.region, workspace_id = local.dr_primary.workspace_id, lake_url = "s3://${local.dr_primary_lake}/" }
  secondary                  = { region = local.cloud.region, workspace_id = module.workspace.workspace_id, lake_url = "s3://${local.cloud.lake_bucket}/" }
  replicate_workspace_assets = local.dr.replicate_workspace_assets
  stable_url                 = local.dr.stable_url
  catalogs                   = [for p in local.dr.catalogs : "${local.dr.primary}_${p}"]
  replica_prefix             = coalesce(try(local.dr.replica_prefix, null), "replica-${local.dr.primary}/")
  depends_on                 = [module.registration]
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
    condition     = !local.dr_secondary || try(local.dr_primary.region, local.cloud.region) != local.cloud.region
    error_message = "The disaster-recovery environment must be in another region than its primary."
  }
}
