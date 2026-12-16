module "account_settings" {
  source                  = "../../../modules/databricks/account-settings"
  disable_legacy_features = try(local.account.disable_legacy_features, false)
  personal_compute        = try(local.account.personal_compute, null)
  network_policies = { for k, p in local.network_policies : k => {
    restriction_mode = p.restriction_mode
    enforcement_mode = try(p.enforcement_mode, "ENFORCED")
    allowed_domains  = try(p.allowed_domains, [])
    allowed_storage  = try(p.allowed_storage, [])
  } }
}
