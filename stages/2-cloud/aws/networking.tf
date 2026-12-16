module "vpc" {
  count            = local.classic ? 1 : 0
  source           = "../../../modules/aws/vpc"
  name             = local.name
  cidr             = local.networking.vpc_cidr
  azs              = local.networking.azs
  private_subnets  = local.networking.private_subnets
  nat_gateway      = local.nat_gateway
  public_subnet    = try(local.networking.public_subnet, null)
  endpoint_subnets = local.privatelink ? try(local.networking.privatelink.endpoint_subnets, []) : []
}

# S3 gateway + STS/Kinesis interface endpoints. Without NAT (no egress) clusters also need the regional
# S3/STS endpoints in their Spark conf (cluster policy, 4-workspace), e.g.
#   spark.hadoop.fs.s3a.endpoint = https://s3.<region>.amazonaws.com
#   spark.hadoop.fs.s3a.stsAssumeRole.stsEndpoint = https://sts.<region>.amazonaws.com
module "vpc_endpoints" {
  count             = local.vpc_endpoints ? 1 : 0
  source            = "../../../modules/aws/vpc-endpoints"
  name              = local.name
  region            = local.general.region
  vpc_id            = module.vpc[0].vpc_id
  subnet_ids        = module.vpc[0].private_subnet_ids
  route_table_ids   = [module.vpc[0].private_route_table_id]
  security_group_id = module.vpc[0].security_group_id
}

module "flow_logs" {
  count                = local.flow_logs ? 1 : 0
  source               = "../../../modules/aws/flow-logs"
  name                 = local.name
  vpc_id               = module.vpc[0].vpc_id
  destination          = try(local.networking.flow_logs.destination, "cloud-watch-logs")
  s3_bucket_arn        = try(local.networking.flow_logs.s3_bucket_arn, null)
  retention_days       = try(local.networking.flow_logs.retention_days, 90)
  permissions_boundary = local.permissions_boundary
}
