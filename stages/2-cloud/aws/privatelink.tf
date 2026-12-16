# Back-end PrivateLink (Enterprise tier): workspace REST API + SCC relay endpoints in dedicated subnets.
# The Databricks endpoint services are regional and have no data source: networking.yaml → privatelink.service_names.
module "privatelink" {
  count                       = local.privatelink ? 1 : 0
  source                      = "../../../modules/aws/privatelink"
  name                        = local.name
  vpc_id                      = module.vpc[0].vpc_id
  subnet_ids                  = module.vpc[0].endpoint_subnet_ids
  workspace_security_group_id = module.vpc[0].security_group_id
  service_names = {
    rest  = local.networking.privatelink.service_names.rest
    relay = local.networking.privatelink.service_names.relay
  }
}
