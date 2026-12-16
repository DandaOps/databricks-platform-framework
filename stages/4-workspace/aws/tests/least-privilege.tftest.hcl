# Every IAM role of stage 4 is <customer>-<env>-* with the bootstrap permissions boundary.
variables {
  config_dir         = "tests/all-options"
  connection_secrets = { crm = { user = "reader", password = "not-a-secret" } } # gitleaks:allow (test dummy)
}

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }
}

mock_provider "databricks" {
  mock_resource "databricks_cluster_policy" {
    defaults = { id = "ABC123" }
  }
  mock_resource "databricks_instance_pool" {
    defaults = { id = "pool-123" }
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
  mock_resource "databricks_credential" {
    defaults = {
      aws_iam_role = {
        role_arn              = "arn:aws:iam::333333333333:role/pure-prod-svc-events"
        external_id           = "ext-456"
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
      metastores = { "pure-eu-central-1" = "12345678-aaaa-bbbb-cccc-1234567890ab" }
      deployers  = {}
      bundles = {
        "sales-dev"  = { id = "9100000000000002", application_id = "b0000000-0000-0000-0000-000000000002" }
        "sales-prod" = { id = "9100000000000004", application_id = "b0000000-0000-0000-0000-000000000004" }
        "ml-dev"     = { id = "9200000000000002", application_id = "c0000000-0000-0000-0000-000000000002" }
        "ml-prod"    = { id = "9200000000000004", application_id = "c0000000-0000-0000-0000-000000000004" }
      }
      service_principals = {}
    }
  }
}

override_data {
  target = data.terraform_remote_state.registration
  values = { outputs = { workspace_url = "https://dbc-33333333-3333.cloud.databricks.com", workspace_id = 3333333333333333 } }
}

override_data {
  target = data.terraform_remote_state.cloud
  values = { outputs = { region = "eu-central-1", aws_account_id = "333333333333", lake_bucket = "pure-prod-lake", kms_key_arn = null } }
}

run "roles_have_permissions_boundary" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = module.uc_role.permissions_boundary == "arn:aws:iam::333333333333:policy/pure-deployer-prod-boundary"
    error_message = "Unity Catalog role boundary"
  }
  assert {
    condition = length(module.service_credential_roles) > 0 && alltrue([
      for k, r in module.service_credential_roles : r.permissions_boundary == "arn:aws:iam::333333333333:policy/pure-deployer-prod-boundary" && startswith(r.name, "pure-prod-")
    ])
    error_message = "service credential roles: <customer>-<env>-* with the boundary"
  }
}
