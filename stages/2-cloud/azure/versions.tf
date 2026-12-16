terraform {
  required_version = ">= 1.10"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

# apply: deployer-<env> (Contributor + conditional Role Based Access Control Administrator +
# <customer>-<env>-lock-operator on this subscription only); plan: reader-<env> (read-only).
# Auth: ARM_USE_OIDC + ARM_CLIENT_ID.
provider "azurerm" {
  features {}
  subscription_id = local.general.subscription_id
  # azurerm 5.x registers nothing by default; the list follows the enabled features (below).
  resource_providers_to_register = local.resource_providers
}

locals {
  resource_providers = distinct(concat(
    [
      "Microsoft.Databricks", "Microsoft.Storage", "Microsoft.Network", "Microsoft.KeyVault",
      "Microsoft.ManagedIdentity", "Microsoft.OperationalInsights", "Microsoft.Insights", "Microsoft.DataFactory",
      "Microsoft.Compute", # workspace VMs and disk encryption sets in the managed resource group
    ],
    local.file_events ? ["Microsoft.EventGrid"] : [],
    local.event_hubs_on ? ["Microsoft.EventHub"] : [],
    try(local.budget.amount, null) != null ? ["Microsoft.Consumption"] : [],
  ))
}
