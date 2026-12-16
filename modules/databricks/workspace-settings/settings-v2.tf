# Workspace settings through the Settings API v2 for settings without a dedicated resource/YAML key.
# Names: workspace keys of the Settings API (settings-metadata endpoint). The YAML type selects the field:
# bool → boolean_val, whole number → integer_val, string → string_val, map → the setting's own message.
variable "settings_v2" {
  type        = any
  description = "Setting name → value (empty = nothing managed)."
  default     = {}
  nullable    = false
  validation {
    condition     = alltrue([for k in keys(var.settings_v2) : !contains(local.settings_v2_reserved, k)])
    error_message = "settings_v2: these settings have their own YAML key or stage: ${join(", ", local.settings_v2_reserved)}."
  }
  validation {
    condition = alltrue([for k, v in var.settings_v2 :
      can(regex("^(true|false|-?[0-9]+|\".*\")$", jsonencode(v))) || contains(keys(local.settings_v2_messages), k)
    ])
    error_message = "settings_v2: maps are only allowed for ${join(", ", keys(local.settings_v2_messages))}; other settings take a bool, whole number or string."
  }
}

variable "settings_v2_reserved" {
  type        = list(string)
  description = "Additional names managed elsewhere (e.g. the workspace_conf keys)."
  default     = []
  nullable    = false
}

locals {
  # Managed by dedicated resources (this module, metastore-assignment in stage 3, account settings in stage 1).
  settings_v2_reserved = concat([
    "aibi_dash_embed_ws_acc_policy", "aibi_dash_embed_ws_apprvd_domains", "aibi_dashboard_embedding_access_policy",
    "aibi_dashboard_embedding_approved_domains", "automatic_cluster_update", "automatic_cluster_update_workspace",
    "default_namespace_ws", "disable_legacy_access", "disable_legacy_dbfs", "restrict_workspace_admins",
    "shield_csp_enablement_ws_db", "shield_esm_enablement_ws_db", "personal_compute", "enableIpAccessLists",
  ], var.settings_v2_reserved)

  # Settings with their own value message (API key and field name) → provider attribute.
  settings_v2_messages = {
    allowedAppsUserApiScopes            = "allowed_apps_user_api_scopes" # Beta: {allowed_scopes: [...]}
    allowed_apps_user_api_scopes        = "allowed_apps_user_api_scopes"
    collaboration_platform_connectivity = "collaboration_platform_connectivity" # {connectivity: ALLOW_ALL | ALLOW_SLACK | ALLOW_TEAMS | DENY_ALL}
    operationalEmailCustomRecipient     = "operational_email_custom_recipient"  # Public Preview, AWS: {email: ...}
    operational_email_custom_recipient  = "operational_email_custom_recipient"
    repo_allowlist_permission           = "repo_allowlist_permission" # Beta: {permission: ...}
    workspace_label                     = "workspace_label"           # Beta: {label: ..., color: ...}
    workspace_dashboard_theme           = "workspace_dashboard_theme" # Beta
  }

  # JSON per field: jsondecode("null") is an untyped null, so every field accepts any setting's value type.
  settings_v2_json = { for k, v in var.settings_v2 : k => {
    boolean_val = contains(["true", "false"], jsonencode(v)) ? jsonencode({ value = v }) : "null"
    integer_val = can(regex("^-?[0-9]+$", jsonencode(v))) ? jsonencode({ value = v }) : "null"
    string_val  = startswith(jsonencode(v), "\"") ? jsonencode({ value = v }) : "null"
    message     = startswith(jsonencode(v), "{") ? jsonencode(v) : "null"
    attribute   = lookup(local.settings_v2_messages, k, "")
  } }
}

resource "databricks_workspace_setting_v2" "this" {
  for_each    = var.settings_v2
  name        = each.key
  boolean_val = jsondecode(local.settings_v2_json[each.key].boolean_val)
  integer_val = jsondecode(local.settings_v2_json[each.key].integer_val)
  string_val  = jsondecode(local.settings_v2_json[each.key].string_val)

  allowed_apps_user_api_scopes        = jsondecode(local.settings_v2_json[each.key].attribute == "allowed_apps_user_api_scopes" ? local.settings_v2_json[each.key].message : "null")
  collaboration_platform_connectivity = jsondecode(local.settings_v2_json[each.key].attribute == "collaboration_platform_connectivity" ? local.settings_v2_json[each.key].message : "null")
  operational_email_custom_recipient  = jsondecode(local.settings_v2_json[each.key].attribute == "operational_email_custom_recipient" ? local.settings_v2_json[each.key].message : "null")
  repo_allowlist_permission           = jsondecode(local.settings_v2_json[each.key].attribute == "repo_allowlist_permission" ? local.settings_v2_json[each.key].message : "null")
  workspace_label                     = jsondecode(local.settings_v2_json[each.key].attribute == "workspace_label" ? local.settings_v2_json[each.key].message : "null")
  workspace_dashboard_theme           = jsondecode(local.settings_v2_json[each.key].attribute == "workspace_dashboard_theme" ? local.settings_v2_json[each.key].message : "null")
}

output "settings_v2" {
  description = "Setting name → value fields set (exactly one)."
  value = { for k, s in databricks_workspace_setting_v2.this : k => [for f, v in {
    boolean_val                         = s.boolean_val
    integer_val                         = s.integer_val
    string_val                          = s.string_val
    allowed_apps_user_api_scopes        = s.allowed_apps_user_api_scopes
    collaboration_platform_connectivity = s.collaboration_platform_connectivity
    operational_email_custom_recipient  = s.operational_email_custom_recipient
    repo_allowlist_permission           = s.repo_allowlist_permission
    workspace_label                     = s.workspace_label
    workspace_dashboard_theme           = s.workspace_dashboard_theme
  } : f if v != null] }
}
