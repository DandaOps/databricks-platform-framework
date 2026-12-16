# Databricks may attach a new workspace to the regional metastore automatically:
# databricks.yaml → metastore_auto_assigned: true adopts the existing assignment instead of failing.
import {
  for_each = local.cloud.metastore_auto_assigned ? toset(["this"]) : toset([])
  to       = module.registration.databricks_metastore_assignment.this
  id       = "${local.cloud.workspace_id}|${local.metastore_id}"
}

module "registration" {
  source = "../../../modules/databricks/metastore-assignment"
  providers = {
    databricks.account   = databricks.account
    databricks.workspace = databricks.workspace
  }
  workspace_id                = local.cloud.workspace_id
  metastore_id                = local.metastore_id
  deployer_env_id             = local.ids.deployers[var.environment].id
  deployer_env_application_id = local.ids.deployers[var.environment].application_id
  deployer_account_id         = local.ids.deployers["account"].id
  deployer_env_features       = local.deployer_features
  restrict_workspace_admins   = try(local.databricks.restrict_workspace_admins, true)
  disable_gov_tag_creation    = try(local.databricks.disable_gov_tag_creation, null)
}
