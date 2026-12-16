terraform {
  required_version = ">= 1.11" # write-only connection options
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.147"
    }
  }
}
