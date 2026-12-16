variables {
  config_dir = "../../../examples/aws"
}

mock_provider "aws" {}

mock_provider "databricks" {
  mock_resource "databricks_cluster_policy" {
    defaults = { id = "ABC123" }
  }
  mock_resource "databricks_storage_credential" {
    defaults = {
      aws_iam_role = {
        role_arn              = "arn:aws:iam::333333333333:role/pure-prod-unity-catalog"
        external_id           = "ext-123"
        unity_catalog_iam_arn = "arn:aws:iam::414351767826:role/unity-catalog-prod-UCMasterRole-14S5ZJVKOTYTL"
      }
    }
  }
  mock_data "databricks_aws_unity_catalog_assume_role_policy" {
    defaults = { json = "{}" }
  }
  mock_data "databricks_aws_unity_catalog_policy" {
    defaults = { json = "{}" }
  }
}

override_data {
  target = data.terraform_remote_state.account
  values = {
    outputs = {
      groups     = { "platform-admins" = "111", "data-engineers" = "222", "data-analysts" = "333", "metastore-admins" = "444" }
      metastores = { "pure-westeurope" = "12345678-aaaa-bbbb-cccc-1234567890ab", "pure-eu-central-1" = "12345678-aaaa-bbbb-cccc-1234567890ab" }
      deployers = {
        account = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" }
        dev     = { id = "9000000000000002", application_id = "a0000000-0000-0000-0000-000000000002" }
        test    = { id = "9000000000000003", application_id = "a0000000-0000-0000-0000-000000000003" }
        prod    = { id = "9000000000000004", application_id = "a0000000-0000-0000-0000-000000000004" }
      }
      bundles = {
        "sales-dev"  = { id = "9100000000000002", application_id = "b0000000-0000-0000-0000-000000000002" }
        "sales-test" = { id = "9100000000000003", application_id = "b0000000-0000-0000-0000-000000000003" }
        "sales-prod" = { id = "9100000000000004", application_id = "b0000000-0000-0000-0000-000000000004" }
      }
      service_principals = {}
    }
  }
}

override_data {
  target = data.terraform_remote_state.registration
  values = { outputs = { workspace_url = "https://dbc-33333333-3333.cloud.databricks.com", workspace_id = 3333333333333333 } }
}

run "prod_with_kms" {
  command = apply
  variables {
    environment = "prod"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = { outputs = { region = "eu-central-1", aws_account_id = "333333333333", lake_bucket = "pure-prod-lake", kms_key_arn = "arn:aws:kms:eu-central-1:333333333333:key/1" } }
  }
  assert {
    condition     = output.catalogs["sales"] == "prod_sales" && output.landing_volumes["sales"] == "/Volumes/prod_sales/landing/files/"
    error_message = "catalog / volume"
  }
  assert {
    condition     = module.uc_role.arn != null && module.uc_role.credential_name == "sc-pure-prod-lake"
    error_message = "UC role wiring"
  }
  assert {
    condition     = output.cluster_policies["sales"] == "bundles-sales"
    error_message = "policy name"
  }
}

run "dev_without_kms" {
  command = apply
  variables {
    environment = "dev"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = { outputs = { region = "eu-central-1", aws_account_id = "222222222222", lake_bucket = "pure-dev-lake", kms_key_arn = null } }
  }
  assert {
    condition     = output.catalogs["sales"] == "dev_sales"
    error_message = "dev"
  }
}
