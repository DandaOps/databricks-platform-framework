# Serverless egress: attach an account network policy (stage 1) to this workspace.
# null = the workspace keeps default-policy.
resource "databricks_workspace_network_option" "this" {
  count             = var.network_policy_id == null ? 0 : 1
  workspace_id      = var.workspace_id
  network_policy_id = var.network_policy_id
}
