module "metastore" {
  source = "../../../modules/databricks/metastore"
  metastores = { for k, m in local.metastores : k => {
    region        = m.region
    delta_sharing = try(m.delta_sharing, null)
  } }
  owner_group = module.identity.metastore_admins_group
  depends_on  = [module.identity]
}
