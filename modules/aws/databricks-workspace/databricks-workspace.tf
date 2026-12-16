# Runs with the account-level provider (account admin only).
locals {
  classic = var.compute_mode == "CLASSIC"
}

# Classic compute plane: cross-account role, root bucket and customer-managed VPC.
resource "databricks_mws_credentials" "this" {
  count            = local.classic ? 1 : 0
  credentials_name = "${var.workspace_name}-credentials"
  role_arn         = var.cross_account_role_arn
}

resource "databricks_mws_storage_configurations" "this" {
  count                      = local.classic ? 1 : 0
  account_id                 = var.databricks_account_id
  storage_configuration_name = "${var.workspace_name}-storage"
  bucket_name                = var.root_bucket
  role_arn                   = var.storage_role_arn # optional: workspace catalog on the root bucket
}

resource "databricks_mws_networks" "this" {
  count              = local.classic ? 1 : 0
  account_id         = var.databricks_account_id
  network_name       = "${var.workspace_name}-network"
  vpc_id             = var.vpc_id
  subnet_ids         = var.subnet_ids
  security_group_ids = [var.security_group_id]
  dynamic "vpc_endpoints" {
    for_each = var.privatelink == null ? [] : [1]
    content {
      dataplane_relay = [databricks_mws_vpc_endpoint.relay[0].vpc_endpoint_id]
      rest_api        = [databricks_mws_vpc_endpoint.rest[0].vpc_endpoint_id]
    }
  }
}

resource "databricks_mws_workspaces" "this" {
  account_id                               = var.databricks_account_id
  workspace_name                           = var.workspace_name
  aws_region                               = var.region
  pricing_tier                             = var.pricing_tier
  compute_mode                             = local.classic ? null : "SERVERLESS" # unset = classic
  credentials_id                           = local.classic ? databricks_mws_credentials.this[0].credentials_id : null
  storage_configuration_id                 = local.classic ? databricks_mws_storage_configurations.this[0].storage_configuration_id : null
  network_id                               = local.classic ? databricks_mws_networks.this[0].network_id : null
  private_access_settings_id               = var.privatelink == null ? null : databricks_mws_private_access_settings.this[0].private_access_settings_id
  managed_services_customer_managed_key_id = local.cmk_managed_services ? databricks_mws_customer_managed_keys.this[0].customer_managed_key_id : null
  storage_customer_managed_key_id          = local.cmk_storage ? databricks_mws_customer_managed_keys.this[0].customer_managed_key_id : null
  custom_tags                              = length(var.custom_tags) == 0 ? null : var.custom_tags
}
