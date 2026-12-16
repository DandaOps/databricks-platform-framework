# The workspace is created in this stage, so no import is needed for the metastore assignment.
module "registration" {
  source = "../../../modules/databricks/metastore-assignment"
  providers = {
    databricks.account   = databricks.account
    databricks.workspace = databricks.workspace
  }
  workspace_id                = module.workspace.workspace_id
  metastore_id                = local.metastore_id
  deployer_env_id             = local.ids.deployers[var.environment].id
  deployer_env_application_id = local.ids.deployers[var.environment].application_id
  deployer_account_id         = local.ids.deployers["account"].id
  deployer_env_features       = local.deployer_features
  restrict_workspace_admins   = try(local.databricks.restrict_workspace_admins, true)
  disable_gov_tag_creation    = try(local.databricks.disable_gov_tag_creation, null)
}
