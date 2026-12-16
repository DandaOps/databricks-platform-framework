terraform {
  required_version = ">= 1.10"
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.147"
    }
  }
}

# deployer-account (account admin). Auth from the environment (DATABRICKS_AUTH_TYPE / client ID).
provider "databricks" {
  host       = "https://accounts.cloud.databricks.com"
  account_id = local.account.databricks_account_id
}
