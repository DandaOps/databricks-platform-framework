# metastores.yaml tag_policies with assigners/managers (fixture tests/tag-policies): one account rule set
# per governed tag in the governance environment.
variables {
  config_dir = "./tests/tag-policies"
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
  mock_resource "databricks_tag_policy" {
    defaults = { id = "tp-0000" }
  }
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
    condition     = jsonencode(sort(keys(module.tag_policy_access[0].rule_sets))) == jsonencode(sort(keys(module.governance[0].tag_policy_ids)))
    error_message = "one rule set per governed tag"
  }
  assert {
    condition     = module.tag_policy_access[0].rule_sets["cost-center"] == "accounts/00000000-0000-0000-0000-000000000000/tagPolicies/tp-0000/ruleSets/default"
    error_message = "rule set named by tag policy ID"
  }
}

run "dev_no_rule_sets" {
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
    condition     = length(module.tag_policy_access) == 0
    error_message = "tag policy access only in the governance environment"
  }
}
