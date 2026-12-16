# Azure OpenAI for Unity Catalog service credentials on the lake access connector (AI Gateway model
# provider services, jobs). databricks.yaml azure_openai_accounts: account resource IDs in this
# environment's subscription (deployer-<env> may assign roles there only).
locals {
  azure_openai_accounts = toset(try(local.databricks.azure_openai_accounts, null) == null ? [] : local.databricks.azure_openai_accounts)
}

resource "azurerm_role_assignment" "azure_openai_user" {
  for_each             = local.azure_openai_accounts
  scope                = each.key
  role_definition_name = "Cognitive Services OpenAI User"
  principal_id         = module.access_connector.principal_id
}

check "azure_openai_in_env_subscription" {
  assert {
    condition = alltrue([for id in local.azure_openai_accounts : can(regex(
      "(?i)^/subscriptions/${local.general.subscription_id}/resourceGroups/[^/]+/providers/Microsoft\\.CognitiveServices/accounts/[^/]+$", id
    ))])
    error_message = "databricks.yaml azure_openai_accounts: Microsoft.CognitiveServices/accounts IDs in subscription ${local.general.subscription_id}."
  }
}
