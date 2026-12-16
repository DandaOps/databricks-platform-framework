# identity.yaml visibility_filters: which IdP groups automatic identity management shows in search and
# pickers (every workspace). Empty = all groups visible.
module "identity_visibility" {
  source     = "../../../modules/databricks/identity-visibility"
  account_id = local.account.databricks_account_id
  group_filters = { for k, f in try(local.identity.visibility_filters, {}) : k => {
    prefix      = try(f.prefix, null)
    regex       = try(f.regex, null)
    external_id = try(f.external_id, null)
  } }
}
