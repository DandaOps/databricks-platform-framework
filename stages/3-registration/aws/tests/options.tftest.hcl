# Stage-3 Databricks options ON (fixture tests/all-options): governance in prod only, NCC + S3 private
# endpoint, egress policy, feature-derived metastore privileges, restricted workspace admins.
variables {
  config_dir = "./tests/all-options"
}

mock_provider "databricks" {
  alias = "account"
  mock_resource "databricks_mws_network_connectivity_config" {
    defaults = { network_connectivity_config_id = "ncc-0000" }
  }
  mock_resource "databricks_mws_workspaces" {
    defaults = { workspace_id = 2222222222222222, workspace_url = "https://dbc-22222222-2222.cloud.databricks.com" }
  }
  mock_resource "databricks_mws_vpc_endpoint" {
    defaults = { vpc_endpoint_id = "11111111-0000-0000-0000-000000000001" }
  }
  mock_resource "databricks_mws_private_access_settings" {
    defaults = { private_access_settings_id = "11111111-0000-0000-0000-000000000002" }
  }
  mock_resource "databricks_mws_customer_managed_keys" {
    defaults = { customer_managed_key_id = "11111111-0000-0000-0000-000000000003" }
  }
}

mock_provider "databricks" {
  alias = "workspace"
}

override_data {
  target = data.terraform_remote_state.account
  values = {
    outputs = {
      metastores = { "pure-eu-central-1" = "12345678-aaaa-bbbb-cccc-1234567890ab" }
      deployers = {
        account = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" }
        prod    = { id = "9000000000000004", application_id = "a0000000-0000-0000-0000-000000000004" }
        dev     = { id = "9000000000000002", application_id = "a0000000-0000-0000-0000-000000000002" }
      }
    }
  }
}

run "prod_governance_env" {
  command = apply
  variables {
    environment = "prod"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        region                    = "eu-central-1", workspace_name = "dbw-pure-prod", pricing_tier = "ENTERPRISE", metastore = "pure-eu-central-1"
        cross_account_role_arn    = "arn:aws:iam::222222222222:role/pure-prod-databricks-cross-account"
        root_bucket               = "pure-prod-dbw-root", vpc_id = "vpc-1", subnet_ids = ["subnet-1", "subnet-2"], security_group_id = "sg-1"
        storage_role_arn          = "arn:aws:iam::222222222222:role/pure-prod-databricks-storage"
        privatelink_vpc_endpoints = { rest = "vpce-0000000000000000a", relay = "vpce-0000000000000000b" }
        workspace_cmk             = { arn = "arn:aws:kms:eu-central-1:222222222222:key/22222222-2222-2222-2222-222222222222", alias = "alias/pure-prod-workspace" }
        log_delivery              = { role_arn = "arn:aws:iam::222222222222:role/pure-prod-databricks-log-delivery", bucket = "pure-prod-audit-logs" }
        lake_bucket               = "pure-prod-lake"
      }
    }
  }
  assert {
    condition     = output.governance && output.ncc_id == "ncc-0000" && length(module.serverless_network.private_endpoint_rules) == 1
    error_message = "governance + NCC with S3 endpoint"
  }
  assert {
    condition     = toset(output.deployer_env_privileges) == toset(["CREATE_CATALOG", "CREATE_EXTERNAL_LOCATION", "CREATE_STORAGE_CREDENTIAL", "CREATE_CONNECTION", "CREATE_SERVICE_CREDENTIAL", "CREATE_SHARE", "CREATE_RECIPIENT"])
    error_message = "privileges derived from features"
  }
  assert {
    condition     = length(module.governance[0].system_schema_grants) == 5
    error_message = "system schema grants"
  }
}

run "dev_not_governance_env" {
  command = apply
  variables {
    environment = "dev"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        region                    = "eu-central-1", workspace_name = "dbw-pure-dev", pricing_tier = "ENTERPRISE", metastore = "pure-eu-central-1"
        cross_account_role_arn    = "arn:aws:iam::222222222222:role/pure-dev-databricks-cross-account"
        root_bucket               = "pure-dev-dbw-root", vpc_id = "vpc-1", subnet_ids = ["subnet-1", "subnet-2"], security_group_id = "sg-1"
        storage_role_arn          = "arn:aws:iam::222222222222:role/pure-dev-databricks-storage"
        privatelink_vpc_endpoints = { rest = "vpce-0000000000000000a", relay = "vpce-0000000000000000b" }
        workspace_cmk             = { arn = "arn:aws:kms:eu-central-1:222222222222:key/22222222-2222-2222-2222-222222222222", alias = "alias/pure-dev-workspace" }
        log_delivery              = { role_arn = "arn:aws:iam::222222222222:role/pure-dev-databricks-log-delivery", bucket = "pure-dev-audit-logs" }
        lake_bucket               = "pure-dev-lake"
      }
    }
  }
  assert {
    condition     = !output.governance && length(module.governance) == 0 && !contains(output.deployer_env_privileges, "CREATE_SHARE")
    error_message = "governance and sharing privileges only in the governance environment"
  }
}
