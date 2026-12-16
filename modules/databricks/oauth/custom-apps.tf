# Custom OAuth app integrations for tools that sign users in with OAuth U2M (PKCE). Public clients only:
# a confidential client gets a Databricks-generated client secret that the provider keeps in state.
resource "databricks_custom_app_integration" "this" {
  for_each      = var.apps
  name          = each.key
  confidential  = false
  redirect_urls = each.value.redirect_urls
  scopes        = each.value.scopes

  dynamic "token_access_policy" {
    for_each = each.value.access_token_ttl_in_minutes == null && each.value.refresh_token_ttl_in_minutes == null ? [] : [1]
    content {
      access_token_ttl_in_minutes  = each.value.access_token_ttl_in_minutes
      refresh_token_ttl_in_minutes = each.value.refresh_token_ttl_in_minutes
    }
  }
}
