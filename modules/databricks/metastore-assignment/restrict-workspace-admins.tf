# Only account admins that are members of the workspace can change this (deployer-account is USER).
# Bundles deploy as their own service principal with run_as = itself, which the restriction allows.
resource "databricks_restrict_workspace_admins_setting" "this" {
  count    = var.restrict_workspace_admins ? 1 : 0
  provider = databricks.workspace
  restrict_workspace_admins {
    status                   = "RESTRICT_TOKENS_AND_JOB_RUN_AS"
    disable_gov_tag_creation = var.disable_gov_tag_creation
  }
  depends_on = [databricks_mws_permission_assignment.deployer_account]
}
