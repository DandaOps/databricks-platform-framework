terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.147"
    }
  }
}

# deployer-<env> IAM role (this AWS account only), from aws-actions/configure-aws-credentials.
provider "aws" {
  region = local.general.region
  default_tags {
    tags = local.tags
  }
}

# Only client-side policy data sources are used here (no Databricks API calls).
provider "databricks" {
  host       = "https://accounts.cloud.databricks.com"
  account_id = local.account.databricks_account_id
}
