module "identity" {
  source                 = "../../../modules/databricks/identity"
  groups                 = local.identity.groups
  metastore_admins_group = try(local.identity.metastore_admins_group, "metastore-admins")
  service_principals     = try(local.identity.service_principals, [])
  deployers              = local.identity.deployers
  bundles                = local.bundles
}
