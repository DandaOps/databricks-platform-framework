# CanNotDelete locks on long-lived resources (workspace, lake, key vaults). Data inside a locked
# storage account can still be deleted; remove the lock before a planned teardown.
resource "azurerm_management_lock" "this" {
  for_each   = var.scopes
  name       = "lock-${each.key}"
  scope      = each.value
  lock_level = "CanNotDelete"
  notes      = "Managed by Terraform (general.yaml locks)."
}
