# disaster-recovery.yaml + general-access.yaml ON (fixture tests/disaster-recovery): environment dr in
# eu-west-1 protects prod in eu-central-1; stable URL, failover group with UC replication, General Access
# endpoint registration.
variables {
  config_dir  = "./tests/disaster-recovery"
  environment = "dr"
}

mock_provider "databricks" {
  alias = "account"
  mock_resource "databricks_mws_workspaces" {
    defaults = { workspace_id = 5555555555555555, workspace_url = "https://dbc-55555555-5555.cloud.databricks.com" }
  }
  mock_resource "databricks_mws_vpc_endpoint" {
    defaults = { vpc_endpoint_id = "11111111-0000-0000-0000-000000000001" }
  }
  mock_resource "databricks_mws_private_access_settings" {
    defaults = { private_access_settings_id = "11111111-0000-0000-0000-000000000002" }
  }
  mock_resource "databricks_disaster_recovery_stable_url" {
    defaults = {
      name                = "accounts/00000000-0000-0000-0000-000000000000/stable-urls/pure-prod"
      url                 = "https://pure.databricks.com/?w=7777777777777777"
      stable_workspace_id = "7777777777777777"
    }
  }
  mock_resource "databricks_disaster_recovery_failover_group" {
    defaults = { name = "accounts/00000000-0000-0000-0000-000000000000/failover-groups/pure-prod" }
  }
  mock_resource "databricks_endpoint" {
    defaults = { endpoint_id = "e0000000-0000-0000-0000-000000000002", state = "APPROVED" }
  }
}

mock_provider "databricks" {
  alias = "workspace"
}

override_data {
  target = data.terraform_remote_state.account
  values = {
    outputs = {
      metastores = { "pure-eu-central-1" = "12345678-aaaa-bbbb-cccc-1234567890ab", "pure-eu-west-1" = "87654321-aaaa-bbbb-cccc-1234567890ab" }
      deployers = {
        account = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" }
        prod    = { id = "9000000000000004", application_id = "a0000000-0000-0000-0000-000000000004" }
        dr      = { id = "9000000000000005", application_id = "a0000000-0000-0000-0000-000000000005" }
      }
    }
  }
}

override_data {
  target = data.terraform_remote_state.cloud
  values = {
    outputs = {
      region                    = "eu-west-1", workspace_name = "dbw-pure-dr", pricing_tier = "ENTERPRISE", metastore = "pure-eu-west-1"
      cross_account_role_arn    = "arn:aws:iam::555555555555:role/pure-dr-databricks-cross-account"
      root_bucket               = "pure-dr-dbw-root", vpc_id = "vpc-5", subnet_ids = ["subnet-5", "subnet-6"], security_group_id = "sg-5"
      privatelink_vpc_endpoints = { rest = "vpce-0000000000000000c", relay = "vpce-0000000000000000d" }
      general_access_endpoint   = { vpc_endpoint_id = "vpce-0000000000000000e" }
      lake_bucket               = "pure-dr-lake"
    }
  }
}

override_data {
  target = data.terraform_remote_state.dr_primary_registration
  values = {
    outputs = { workspace_id = 2222222222222222, region = "eu-central-1" }
  }
}

override_data {
  target = data.terraform_remote_state.dr_primary_cloud
  values = {
    outputs = { lake_bucket = "pure-prod-lake" }
  }
}

run "secondary_environment" {
  command = apply
  assert {
    condition     = output.disaster_recovery.failover_group == "accounts/00000000-0000-0000-0000-000000000000/failover-groups/pure-prod"
    error_message = "failover group"
  }
  assert {
    condition     = jsonencode(output.disaster_recovery.workspace_ids) == jsonencode(["2222222222222222", "5555555555555555"]) && jsonencode(output.disaster_recovery.catalogs) == jsonencode(["prod_sales"])
    error_message = "workspace set primary + secondary, catalogs <primary>_<product>"
  }
  assert {
    condition = jsonencode(output.disaster_recovery.location_mappings) == jsonencode([{ name = "lake", uri_by_region = [
      { region = "eu-central-1", uri = "s3://pure-prod-lake/*" },
      { region = "eu-west-1", uri = "s3://pure-dr-lake/replica-prod/*" },
    ] }])
    error_message = "primary lake → dedicated prefix of the secondary lake: ${jsonencode(output.disaster_recovery.location_mappings)}"
  }
  assert {
    condition     = output.disaster_recovery.stable_url.url == "https://pure.databricks.com/?w=7777777777777777"
    error_message = "stable URL"
  }
  assert {
    condition     = output.general_access_endpoint_id == "e0000000-0000-0000-0000-000000000002"
    error_message = "General Access endpoint registered"
  }
}

run "same_region_rejected" {
  command = plan
  override_data {
    target = data.terraform_remote_state.dr_primary_registration
    values = {
      outputs = { workspace_id = 2222222222222222, region = "eu-west-1" }
    }
  }
  expect_failures = [output.disaster_recovery]
}

run "template_defaults_off" {
  command = apply
  variables {
    config_dir  = "../../../examples/aws"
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
        workspace_cmk          = { arn = "arn:aws:kms:eu-central-1:333333333333:key/33333333-3333-3333-3333-333333333333", alias = "alias/pure-prod-workspace" }
        storage_role_arn       = "arn:aws:iam::333333333333:role/pure-prod-databricks-storage"
        lake_bucket            = "pure-prod-lake"
      }
    }
  }
  assert {
    condition     = output.disaster_recovery == null && output.general_access_endpoint_id == null && length(module.disaster_recovery) == 0
    error_message = "disaster recovery and General Access off in the template"
  }
}
