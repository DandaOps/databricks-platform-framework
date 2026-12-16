terraform {
  required_version = ">= 1.10"
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.147"
    }
  }
}

# deployer-account: account API.
provider "databricks" {
  alias      = "account"
  host       = "https://accounts.azuredatabricks.net"
  account_id = local.account.databricks_account_id
}

# deployer-account: this workspace (Unity Catalog grants are workspace-level APIs).
provider "databricks" {
  alias = "workspace"
  host  = local.cloud.workspace_url
}
