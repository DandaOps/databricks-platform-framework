# RSA key for customer-managed keys (Databricks managed services, managed disks, DBFS root).
# Creating the key is a data-plane call: the deployer needs Key Vault Crypto Officer and network
# access to the vault (public endpoint, or a runner inside the network when the vault firewall is on).
resource "azurerm_key_vault_key" "this" {
  name         = var.name
  key_vault_id = var.key_vault_id
  key_type     = "RSA"
  key_size     = var.key_size
  key_opts     = ["wrapKey", "unwrapKey", "encrypt", "decrypt", "sign", "verify"]
  tags         = var.tags

  # Automatic rotation creates a new version; the next apply moves the workspace to it.
  # Databricks needs the previous version for 24 hours after a rotation: never disable old versions early.
  dynamic "rotation_policy" {
    for_each = var.rotate_after == null ? [] : [1]
    content {
      expire_after         = var.expire_after
      notify_before_expiry = var.expire_after == null ? null : "P30D"
      automatic {
        time_after_creation = var.rotate_after
      }
    }
  }
}
