# identity.yaml: account token federation policies (IdP-issued tokens for Databricks APIs) and custom
# OAuth app integrations (public clients). Both off by default.
module "oauth" {
  source = "../../../modules/databricks/oauth"
  federation_policies = { for k, p in try(local.identity.federation_policies, {}) : k => {
    issuer        = p.issuer
    audiences     = try(p.audiences, null)
    subject_claim = try(p.subject_claim, null)
    description   = try(p.description, null)
  } }
  apps = { for k, a in try(local.identity.oauth_apps, {}) : k => {
    redirect_urls                = a.redirect_urls
    scopes                       = try(a.scopes, null)
    access_token_ttl_in_minutes  = try(a.access_token_ttl_in_minutes, null)
    refresh_token_ttl_in_minutes = try(a.refresh_token_ttl_in_minutes, null)
  } }
}
