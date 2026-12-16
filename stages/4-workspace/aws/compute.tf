module "compute" {
  source      = "../../../modules/databricks/compute"
  environment = var.environment
  policies = { for p, c in try(local.compute.policies, {}) : p => {
    node_types             = c.node_types
    max_workers            = c.max_workers
    bundles_application_id = local.ids.bundles["${p}-${var.environment}"].application_id
    spark_version_regex    = try(c.spark_version_regex, null)
    policy_family_id       = try(c.policy_family_id, null)
    max_clusters_per_user  = try(c.max_clusters_per_user, null)
    instance_pools         = try(c.instance_pools, [])
    libraries              = try(c.libraries, [])
    interactive = try(c.interactive.enabled, false) ? {
      user_groups                 = try(c.interactive.user_groups, [])
      max_workers                 = try(c.interactive.max_workers, null)
      data_security_mode          = try(c.interactive.data_security_mode, null)
      autotermination_minutes     = try(c.interactive.autotermination_minutes, null)
      autotermination_max_minutes = try(c.interactive.autotermination_max_minutes, null)
      max_clusters_per_user       = try(c.interactive.max_clusters_per_user, null)
      policy_family_id            = try(c.interactive.policy_family_id, null)
    } : null
  } }
  instance_pools = { for n, c in try(local.compute.instance_pools, {}) : n => {
    node_type                = c.node_type
    min_idle                 = try(c.min_idle, null)
    max_capacity             = try(c.max_capacity, null)
    idle_minutes             = try(c.idle_minutes, null)
    preloaded_spark_versions = try(c.preloaded_spark_versions, null)
    tags                     = try(c.tags, null)
    products                 = { for p in try(c.products, []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
    user_groups              = try(c.user_groups, null)
    alternate_node_types     = try(c.alternate_node_types, null)
    availability             = try(c.availability, null)
  } }
  warehouses = { for w, c in try(local.compute.warehouses, {}) : w => {
    size                 = try(c.size, "2X-Small")
    min_clusters         = try(c.min_clusters, null)
    max_clusters         = try(c.max_clusters, 1)
    auto_stop_mins       = try(c.auto_stop_mins, 10)
    serverless           = try(c.serverless, true)
    warehouse_type       = try(c.warehouse_type, null)
    enable_photon        = try(c.enable_photon, null)
    spot_instance_policy = try(c.spot_instance_policy, null)
    statement_timeout    = try(c.statement_timeout, null)
    channel              = try(c.channel, null)
    max_dbu              = try(c.max_dbu, null)
    tags                 = try(c.tags, null)
    user_groups          = try(c.user_groups, [])
    products             = { for p in try(c.products, []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
  } }
  # No internet egress (2-cloud without NAT): pin S3/STS to the regional endpoints (VPC endpoints).
  fixed_spark_conf = try(local.compute.regional_endpoints, false) ? {
    "spark.hadoop.fs.s3a.endpoint"                  = "https://s3.${local.cloud.region}.amazonaws.com"
    "spark.hadoop.fs.s3a.stsAssumeRole.stsEndpoint" = "https://sts.${local.cloud.region}.amazonaws.com"
  } : {}
  serverless_interactive_groups = try(local.compute.serverless_compute.interactive_groups, null)
  serverless_automated_groups   = try(local.compute.serverless_compute.automated_groups, null)
  serverless_bundles            = local.bundles
  depends_on                    = [module.workspace_access, module.workspace_settings]
}
