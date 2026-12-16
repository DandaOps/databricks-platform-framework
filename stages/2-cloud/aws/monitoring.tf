module "log_delivery" {
  count                   = local.log_delivery_enabled ? 1 : 0
  source                  = "../../../modules/aws/log-delivery"
  bucket_name             = local.monitoring.log_delivery.bucket
  role_name               = "${local.name}-databricks-log-delivery"
  databricks_account_id   = local.account.databricks_account_id
  deny_insecure_transport = local.tls_only
  access_logging          = local.access_logs ? { target_bucket = module.access_logs_bucket[0].bucket } : null
  permissions_boundary    = local.permissions_boundary
}
