locals {
  # compute.yaml base_environments / default_base_environment / sql_global_config (all opt-in).
  ws_base_environments = { for id, e in merge({}, try(local.compute.base_environments, {})) : id => {
    display_name = try(e.display_name, id)
    filepath     = e.filepath
    type         = try(e.type, "CPU")
  } }
  ws_default_base_environment = (try(local.compute.default_base_environment.cpu, null) == null && try(local.compute.default_base_environment.gpu, null) == null) ? null : {
    cpu = try(local.compute.default_base_environment.cpu, null)
    gpu = try(local.compute.default_base_environment.gpu, null)
  }
  ws_sql_global_config = try(local.compute.sql_global_config.enabled, false) ? {
    security_policy   = try(local.compute.sql_global_config.security_policy, null)
    sql_config_params = { for k, v in merge({}, try(local.compute.sql_global_config.sql_config_params, {})) : k => tostring(v) }
  } : null
}

# Workspace base environments and SQL global configuration (workspace admin). Separate instance of the
# compute module: only these inputs are set, so no policy, pool or warehouse is duplicated.
module "ws_compute" {
  source                   = "../../../modules/databricks/compute"
  environment              = var.environment
  base_environments        = local.ws_base_environments
  default_base_environment = local.ws_default_base_environment
  sql_global_config        = local.ws_sql_global_config
}
