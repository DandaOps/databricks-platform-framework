variables {
  config_dir = "../../../examples/aws"
}

mock_provider "databricks" {
  alias = "account"
  mock_resource "databricks_mws_workspaces" {
    defaults = { workspace_id = 3333333333333333, workspace_url = "https://dbc-33333333-3333.cloud.databricks.com" }
  }
}

mock_provider "databricks" {
  alias = "workspace"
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

run "prod_with_log_delivery" {
  command = apply
  variables {
    environment = "prod"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        region                 = "eu-central-1", workspace_name = "dbw-pure-prod", pricing_tier = "ENTERPRISE", metastore = "pure-eu-central-1"
        cross_account_role_arn = "arn:aws:iam::333333333333:role/pure-prod-databricks-cross-account"
        root_bucket            = "pure-prod-dbw-root", vpc_id = "vpc-1", subnet_ids = ["subnet-1", "subnet-2"], security_group_id = "sg-1"
        log_delivery           = { role_arn = "arn:aws:iam::333333333333:role/pure-prod-databricks-log-delivery", bucket = "pure-prod-audit-logs" }
      }
    }
  }
  assert {
    condition     = output.workspace_url == "https://dbc-33333333-3333.cloud.databricks.com"
    error_message = "workspace"
  }
  assert {
    condition     = module.registration.metastore_id == "12345678-aaaa-bbbb-cccc-1234567890ab"
    error_message = "metastore assignment"
  }
}

run "dev_without_log_delivery" {
  command = apply
  variables {
    environment = "dev"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        region                 = "eu-central-1", workspace_name = "dbw-pure-dev", pricing_tier = "ENTERPRISE", metastore = "pure-eu-central-1"
        cross_account_role_arn = "arn:aws:iam::222222222222:role/pure-dev-databricks-cross-account"
        root_bucket            = "pure-dev-dbw-root", vpc_id = "vpc-1", subnet_ids = ["subnet-1", "subnet-2"], security_group_id = "sg-1"
        log_delivery           = null
      }
    }
  }
  assert {
    condition     = module.registration.metastore_id == "12345678-aaaa-bbbb-cccc-1234567890ab"
    error_message = "dev"
  }
}
