# Metastore-wide governance, applied once: by the environment named in metastores.yaml governance_env.
# deployer-account is account admin and metastore-admins member (system tables, allowlists, tags).
module "governance" {
  source                = "../../../modules/databricks/governance"
  count                 = local.governance_env ? 1 : 0
  providers             = { databricks = databricks.workspace }
  system_schema_grants  = try(local.metastore.system_tables.grants, {})
  enable_system_schemas = try(local.metastore.system_tables.enable, [])
  artifact_allowlist    = try(local.metastore.artifact_allowlist, {})
  tag_policies = { for k, t in try(local.metastore.tag_policies, {}) : k => {
    description = try(t.description, null)
    values      = try(t.values, [])
  } }
  depends_on = [module.registration]
}

# Who may assign / manage each governed tag (account-level rule set per tag policy, authoritative; account
# admins keep full rights): every deployer-<env> tags the catalogs and schemas it creates in stage 4,
# plus the groups from metastores.yaml tag_policies.<key>.assigners / managers.
module "tag_policy_access" {
  source     = "../../../modules/databricks/tag-policy-access"
  count      = local.governance_env ? 1 : 0
  providers  = { databricks = databricks.account }
  account_id = local.account.databricks_account_id
  tag_policies = { for k, t in try(local.metastore.tag_policies, {}) : k => {
    id = module.governance[0].tag_policy_ids[k]
    assigners = concat(
      [for e, d in local.ids.deployers : "servicePrincipals/${d.application_id}" if e != "account"],
      [for g in try(t.assigners, []) : "groups/${g}"],
    )
    managers = [for g in try(t.managers, []) : "groups/${g}"]
  } }
}
