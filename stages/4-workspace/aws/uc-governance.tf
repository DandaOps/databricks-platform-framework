# Unity Catalog governance on the platform's catalogs: tags, data classification, schema-level anomaly
# detection, ABAC policies, access request destinations (unity-catalog.yaml catalogs.<product>.*).
module "uc_governance" {
  source      = "../../../modules/databricks/uc-governance"
  environment = var.environment
  catalogs    = module.unity_catalog.catalogs
  # "/Volumes/<catalog>/landing/files/" → "<catalog>.landing"
  landing_schemas = { for p, v in module.unity_catalog.landing_volumes : p => join(".", slice(split("/", v), 2, 4)) }
  catalog_tags    = try(local.uc.catalog_tags, null)
  products = { for p, c in local.catalogs : p => {
    tags                = try(c.tags, null)
    landing_tags        = try(c.landing_tags, null)
    data_classification = try(c.data_classification, null)
    anomaly_detection = { for s, a in merge(try(c.anomaly_detection, null)) : s => {
      excluded_tables = try(a.excluded_tables, null)
      # security.yaml notification_destinations names
      destination_ids = [for n in coalesce(try(a.notify, null), []) : module.notifications.ids[n]]
    } }
    access_requests = try(c.access_requests, null)
    policies        = try(c.policies, null)
  } }
}

# Public Preview. Discover domains on governed tags: account-wide, governance environment only.
module "domains" {
  source = "../../../modules/databricks/domains"
  domains = { for k, d in local.uc_domains : k => {
    subtitle            = try(d.subtitle, null)
    description         = try(d.description, null)
    draft               = try(d.draft, null)
    icon                = try(d.icon, null)
    business_owner_ids  = [for g in coalesce(try(d.business_owners, null), []) : tonumber(local.ids.groups[g])]
    technical_owner_ids = [for g in coalesce(try(d.technical_owners, null), []) : tonumber(local.ids.groups[g])]
  } }
}

# Delta Sharing recipient side (Databricks-to-Databricks): catalogs <env>_<name> from received shares.
module "received_shares" {
  source      = "../../../modules/databricks/received-shares"
  environment = var.environment
  catalogs = { for k, s in local.uc_received_shares : k => {
    provider      = s.provider
    share         = s.share
    reader_groups = try(s.reader_groups, null)
    products      = { for p in coalesce(try(s.products, null), []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
    comment       = try(s.comment, null)
  } }
  depends_on = [module.workspace_access]
}
