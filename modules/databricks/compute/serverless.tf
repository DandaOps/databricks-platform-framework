# Default serverless computes. Authoritative ACLs; the lookups by type need the serverless compute
# preview APIs in the workspace (provider docs), so both are opt-in (null = Databricks default: all users).
resource "databricks_permissions" "serverless_interactive" {
  count                      = var.serverless_interactive_groups == null ? 0 : 1
  default_serverless_compute = "INTERACTIVE"

  dynamic "access_control" {
    for_each = toset(var.serverless_interactive_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }
}

# Serverless jobs and pipelines: the listed groups plus every bundles service principal of this workspace.
resource "databricks_permissions" "serverless_automated" {
  count                  = var.serverless_automated_groups == null ? 0 : 1
  default_compute_policy = "AUTOMATED"

  dynamic "access_control" {
    for_each = toset(var.serverless_automated_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }

  dynamic "access_control" {
    for_each = var.serverless_bundles
    content {
      service_principal_name = access_control.value
      permission_level       = "CAN_USE"
    }
  }
}
