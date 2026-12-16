module "security" {
  source          = "../../../modules/databricks/security"
  workspace_conf  = { for k, v in try(local.security.workspace_conf, {}) : k => tostring(v) }
  ip_access_lists = { for k, v in try(local.security.ip_access_lists, {}) : k => { type = try(v.type, "ALLOW"), cidrs = v.cidrs } }
  secret_scopes   = local.secret_scopes
  token_users     = try(local.security.token_users, [])
  password_users  = try(local.security.password_users, null)
  depends_on      = [module.workspace_access]
}

module "notifications" {
  source          = "../../../modules/databricks/notifications"
  destinations    = { for k, d in try(local.security.notification_destinations, {}) : k => { type = try(d.type, null), emails = try(d.emails, null) } }
  secrets         = var.notification_secrets
  secrets_version = try(local.security.notification_secrets_version, 1)
}
