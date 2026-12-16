# Serverless usage policy per bundles service principal (default on) + optional budgets.
module "cost" {
  source     = "../../../modules/databricks/cost"
  account_id = local.account.databricks_account_id
  bundles = try(local.account.bundles_budget_policies, true) ? { for k, m in local.bundles_meta : k => merge(m, {
    application_id = module.identity.bundles[k].application_id
  }) } : {}
  budgets = { for k, b in local.budgets : k => {
    amount_usd    = b.amount_usd
    emails        = b.emails
    tags          = try(b.tags, {})
    workspace_ids = try(b.workspace_ids, [])
  } }
}
