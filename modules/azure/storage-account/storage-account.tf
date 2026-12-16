resource "azurerm_storage_account" "this" {
  name                            = var.name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = var.replication
  account_kind                    = "StorageV2"
  is_hns_enabled                  = var.hns_enabled
  shared_access_key_enabled       = false # Entra ID only
  allow_nested_items_to_be_public = false
  min_tls_version                 = "TLS1_2"
  public_network_access           = var.public_network_access_enabled ? "Enabled" : "Disabled"
  # Second encryption layer at the infrastructure level; changing it recreates the account.
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled
  tags                              = var.tags

  # Soft delete for blobs and containers (supported with hierarchical namespace; versioning is not).
  dynamic "blob_properties" {
    for_each = var.blob_delete_retention_days == null && var.container_delete_retention_days == null ? [] : [1]
    content {
      dynamic "delete_retention_policy" {
        for_each = var.blob_delete_retention_days == null ? [] : [var.blob_delete_retention_days]
        content {
          days = delete_retention_policy.value
        }
      }
      dynamic "container_delete_retention_policy" {
        for_each = var.container_delete_retention_days == null ? [] : [var.container_delete_retention_days]
        content {
          days = container_delete_retention_policy.value
        }
      }
    }
  }

  dynamic "network_rules" {
    for_each = var.network_rules == null ? [] : [var.network_rules]
    content {
      default_action = "Deny"
      bypass         = network_rules.value.bypass
      ip_rules       = network_rules.value.ip_rules
      dynamic "private_link_access" {
        for_each = network_rules.value.resource_access_ids
        content {
          endpoint_resource_id = private_link_access.value
        }
      }
    }
  }
}

resource "azurerm_storage_container" "this" {
  for_each           = toset(var.containers)
  name               = each.key
  storage_account_id = azurerm_storage_account.this.id
}
