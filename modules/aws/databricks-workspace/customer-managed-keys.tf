# Workspace customer-managed key (Enterprise tier). Irreversible: once set, a workspace cannot go back to
# Databricks-managed keys, and the storage key cannot be replaced by another key.
locals {
  cmk_managed_services = var.customer_managed_key == null ? false : var.customer_managed_key.managed_services
  cmk_storage          = var.customer_managed_key == null ? false : var.customer_managed_key.storage
}

resource "databricks_mws_customer_managed_keys" "this" {
  count      = var.customer_managed_key == null ? 0 : 1
  account_id = var.databricks_account_id
  use_cases  = concat(local.cmk_managed_services ? ["MANAGED_SERVICES"] : [], local.cmk_storage ? ["STORAGE"] : [])
  aws_key_info {
    key_arn   = var.customer_managed_key.key_arn
    key_alias = var.customer_managed_key.key_alias
  }
}
