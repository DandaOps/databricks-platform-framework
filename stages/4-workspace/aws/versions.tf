terraform {
  required_version = ">= 1.11" # write-only connection options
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

# deployer-<env> IAM role: Unity Catalog IAM role in this account.
provider "aws" {
  region = local.cloud.region
  default_tags {
    tags = try(local.general.tags, {})
  }
}

# deployer-<env> (workspace ADMIN from 3-registration), github-oidc.
provider "databricks" {
  host = local.workspace_url
}
