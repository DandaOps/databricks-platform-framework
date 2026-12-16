# Managed identity used by the Unity Catalog storage credential (and service credentials).
# UserAssigned: the identity outlives the connector and can be shared; the storage credential
# then also needs managed_identity_id (output managed_identity_id).
resource "azurerm_user_assigned_identity" "this" {
  count               = var.identity_type == "UserAssigned" ? 1 : 0
  name                = "id-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_databricks_access_connector" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  identity {
    type         = var.identity_type
    identity_ids = var.identity_type == "UserAssigned" ? [azurerm_user_assigned_identity.this[0].id] : null
  }
}

locals {
  principal_id = var.identity_type == "UserAssigned" ? azurerm_user_assigned_identity.this[0].principal_id : azurerm_databricks_access_connector.this.identity[0].principal_id
}

resource "azurerm_role_assignment" "storage" {
  for_each             = var.storage_accounts
  scope                = each.value
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = local.principal_id
}

# Extra roles, e.g. managed file events (Storage Queue Data Contributor, Storage Account Contributor,
# EventGrid EventSubscription Contributor) or Azure Event Hubs Data Receiver.
resource "azurerm_role_assignment" "this" {
  for_each             = var.role_assignments
  scope                = each.value.scope
  role_definition_name = each.value.role
  principal_id         = local.principal_id
}
