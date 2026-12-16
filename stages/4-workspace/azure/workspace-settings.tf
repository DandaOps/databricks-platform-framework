# Workspace settings (workspace admin). Compliance profile / enhanced monitoring: azurerm in 2-cloud.
module "workspace_settings" {
  source                = "../../../modules/databricks/workspace-settings"
  default_catalog       = try(local.security.legacy.default_catalog, null)
  disable_legacy_access = try(local.security.legacy.disable_access, false)
  disable_legacy_dbfs   = try(local.security.legacy.disable_dbfs, false)
  aibi_embedding_policy = try(local.security.aibi_embedding.access_policy, null)
  aibi_approved_domains = try(local.security.aibi_embedding.approved_domains, [])
}
