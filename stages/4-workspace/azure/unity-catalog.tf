module "unity_catalog" {
  source                    = "../../../modules/databricks/unity-catalog"
  customer                  = local.account.customer
  environment               = var.environment
  lake_url                  = local.lake_url
  azure_access_connector_id = local.cloud.access_connector_id
  azure_managed_identity_id = try(local.cloud.access_connector_managed_identity_id, null)
  # Managed file events: Databricks creates the queue in the lake's resource group (roles from 2-cloud).
  azure_file_events = try(local.uc.file_events, false) ? {
    resource_group  = local.cloud.resource_group_name
    subscription_id = split("/", local.cloud.lake_id)[2]
  } : null
  products = { for p, c in local.catalogs : p => {
    bundles_application_id  = local.bundles[p]
    reader_groups           = try(c.reader_groups, [])
    owner                   = try(c.owner, null)
    predictive_optimization = try(c.predictive_optimization, null)
    bindings                = { for ws, mode in try(c.bindings, {}) : tostring(ws) => mode }
  } }
  bundles_catalog_privileges = try(local.uc.bundles_privileges, null)
  reader_privileges          = try(local.uc.reader_privileges, null)
  browse_principals          = try(local.uc.browse_principals, null)
  lake_bindings              = [for ws in try(local.uc.lake_bindings, []) : tostring(ws)]
  file_events                = try(local.uc.file_events, false)
  depends_on                 = [module.workspace_access]
}
