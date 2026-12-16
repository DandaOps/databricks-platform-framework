module "resource_group" {
  source   = "../../../modules/azure/resource-group"
  name     = "rg-${local.name}-platform"
  location = local.general.location
  tags     = local.tags
}

# Optional monthly budget on the environment subscription (general.yaml budget.amount: null = off).
locals {
  budget = try(local.general.budget, {})
}

module "budget" {
  count           = try(local.budget.amount, null) != null ? 1 : 0
  source          = "../../../modules/azure/budget"
  name            = "budget-${local.name}"
  subscription_id = local.general.subscription_id
  amount          = local.budget.amount
  start_date      = local.budget.start_date
  thresholds      = try(local.budget.thresholds, [80, 100])
  contact_emails  = local.budget.emails
}

# Optional CanNotDelete locks (general.yaml locks: true). deployer-<env> has Contributor + conditional
# Role Based Access Control Administrator + <customer>-<env>-lock-operator (Contributor alone cannot
# manage locks); remove a lock before deleting the resource on purpose.
module "locks" {
  count  = try(local.general.locks, false) ? 1 : 0
  source = "../../../modules/azure/management-lock"
  scopes = merge(
    { workspace = module.workspace.id, lake = module.lake.id },
    local.key_vault_enabled ? { key-vault = module.key_vault[0].id } : {},
    local.cmk_enabled ? { cmk-vault = module.cmk_vault[0].id } : {},
  )
}
