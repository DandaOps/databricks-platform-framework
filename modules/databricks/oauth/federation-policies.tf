# Account-wide token federation: Databricks accepts tokens from this issuer (IdP) for its APIs; the token
# subject must match a user or service principal synced from the IdP (SCIM / automatic identity
# management). Public keys come from the issuer's well-known endpoint (no jwks_uri / jwks_json).
resource "databricks_account_federation_policy" "this" {
  for_each    = var.federation_policies
  policy_id   = each.key
  description = each.value.description
  oidc_policy = {
    issuer        = each.value.issuer
    audiences     = each.value.audiences
    subject_claim = each.value.subject_claim
  }
}
