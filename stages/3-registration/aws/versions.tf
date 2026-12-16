terraform {
  required_version = ">= 1.10"
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.147"
    }
  }
}

# deployer-account: account API (credentials, storage, network, workspace).
provider "databricks" {
  alias      = "account"
  host       = "https://accounts.cloud.databricks.com"
  account_id = local.account.databricks_account_id
}

# deployer-account: the workspace created here (URL known after apply).
provider "databricks" {
  alias = "workspace"
  host  = module.workspace.workspace_url
}
