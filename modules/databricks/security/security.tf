locals {
  conf = merge(
    var.workspace_conf,
    length(var.ip_access_lists) > 0 ? { enableIpAccessLists = "true" } : {},
  )
}

resource "databricks_workspace_conf" "this" {
  count         = length(local.conf) > 0 ? 1 : 0
  custom_config = local.conf
}

resource "databricks_ip_access_list" "this" {
  for_each     = var.ip_access_lists
  label        = each.key
  list_type    = each.value.type
  ip_addresses = each.value.cidrs
  depends_on   = [databricks_workspace_conf.this]
}

# Azure Key Vault-backed scopes require Azure (Entra) authentication — github-oidc-azure qualifies.
resource "databricks_secret_scope" "this" {
  for_each = var.secret_scopes
  name     = each.key

  dynamic "keyvault_metadata" {
    for_each = each.value.key_vault_id == null ? [] : [1]
    content {
      resource_id = each.value.key_vault_id
      dns_name    = each.value.key_vault_uri
    }
  }
}

resource "databricks_secret_acl" "this" {
  for_each   = { for p in flatten([for s, v in var.secret_scopes : [for pr, perm in v.acls : { scope = s, principal = pr, permission = perm }]]) : "${p.scope}/${p.principal}" => p }
  scope      = databricks_secret_scope.this[each.value.scope].name
  principal  = each.value.principal
  permission = each.value.permission
}

# READ for bundles-<product>-<env> of the listed products (keyed by product: static).
resource "databricks_secret_acl" "products" {
  for_each   = { for p in flatten([for s, v in var.secret_scopes : [for pr, app in v.products : { scope = s, product = pr, principal = app }]]) : "${p.scope}/${p.product}" => p }
  scope      = databricks_secret_scope.this[each.value.scope].name
  principal  = each.value.principal
  permission = "READ"
}
