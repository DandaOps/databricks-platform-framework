# Workspace settings (workspace admin). Compliance: Enhanced Security and Compliance add-on; the
# compliance security profile is irreversible and restarts compute (compute depends on this module).
module "workspace_settings" {
  source                       = "../../../modules/databricks/workspace-settings"
  default_catalog              = try(local.security.legacy.default_catalog, null)
  disable_legacy_access        = try(local.security.legacy.disable_access, false)
  disable_legacy_dbfs          = try(local.security.legacy.disable_dbfs, false)
  aibi_embedding_policy        = try(local.security.aibi_embedding.access_policy, null)
  aibi_approved_domains        = try(local.security.aibi_embedding.approved_domains, [])
  compliance_security_profile  = try(local.security.compliance.security_profile.enabled, false) ? { standards = local.security.compliance.security_profile.standards } : null
  enhanced_security_monitoring = try(local.security.compliance.enhanced_security_monitoring, false)
  automatic_cluster_update = try(local.security.compliance.automatic_cluster_update.enabled, false) ? {
    day_of_week                = try(local.security.compliance.automatic_cluster_update.day_of_week, null)
    frequency                  = try(local.security.compliance.automatic_cluster_update.frequency, null)
    hour                       = try(local.security.compliance.automatic_cluster_update.hour, null)
    restart_even_if_no_updates = try(local.security.compliance.automatic_cluster_update.restart_even_if_no_updates, null)
  } : null
}
