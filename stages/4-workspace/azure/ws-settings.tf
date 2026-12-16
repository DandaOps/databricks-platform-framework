locals {
  # security.yaml settings_v2 (Settings API v2) and restricted_sharing_groups (account group names).
  ws_settings_v2               = merge({}, try(local.security.settings_v2, {}))
  ws_restricted_sharing_groups = { for g in coalesce(try(local.security.restricted_sharing_groups, null), []) : g => local.ids.groups[g] }
}

# Settings v2 and RBAC sharing restrictions (workspace admin). Separate instance of the workspace-settings
# module: only its settings-v2 / restricted-sharing inputs are set, so no other resource is duplicated.
module "ws_settings" {
  source                    = "../../../modules/databricks/workspace-settings"
  settings_v2               = local.ws_settings_v2
  settings_v2_reserved      = keys(merge({}, try(local.security.workspace_conf, {}))) # workspace_conf owns these keys
  restricted_sharing_groups = local.ws_restricted_sharing_groups
  depends_on                = [module.workspace_access]
}
