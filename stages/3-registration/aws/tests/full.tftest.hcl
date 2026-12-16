# Workspace registration with every optional feature ON, and the SERVERLESS variant
# (fixtures = the 2-cloud fixtures; counts come from that YAML, values from the mocked 2-cloud state).
variables {
  config_dir = "./tests/fixtures"
}

mock_provider "databricks" {
  alias = "account"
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
        account    = { id = "9000000000000001", application_id = "a0000000-0000-0000-0000-000000000001" }
        full       = { id = "9000000000000002", application_id = "a0000000-0000-0000-0000-000000000002" }
        serverless = { id = "9000000000000002", application_id = "a0000000-0000-0000-0000-000000000002" }
      }
    }
  }
}

run "classic_all_options" {
  command = apply
  variables {
    environment = "full"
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
      }
    }
  }
  assert {
    condition     = output.compute_mode == "CLASSIC" && output.network_id != null && output.private_access_settings_id == "11111111-0000-0000-0000-000000000002"
    error_message = "classic workspace with private access settings"
  }
  assert {
    condition     = output.workspace_url == "https://dbc-22222222-2222.cloud.databricks.com" && module.registration.metastore_id == "12345678-aaaa-bbbb-cccc-1234567890ab"
    error_message = "workspace + metastore assignment"
  }
}

run "serverless" {
  command = apply
  variables {
    environment = "serverless"
  }
  override_data {
    target = data.terraform_remote_state.cloud
    values = {
      outputs = {
        region                 = "eu-central-1", workspace_name = "dbw-pure-dev", pricing_tier = "ENTERPRISE", metastore = "pure-eu-central-1"
        cross_account_role_arn = null, root_bucket = null, vpc_id = null, subnet_ids = null, security_group_id = null
        storage_role_arn       = null, privatelink_vpc_endpoints = null
        workspace_cmk          = { arn = "arn:aws:kms:eu-central-1:222222222222:key/22222222-2222-2222-2222-222222222222", alias = "alias/pure-dev-workspace" }
        log_delivery           = { role_arn = "arn:aws:iam::222222222222:role/pure-dev-databricks-log-delivery", bucket = "pure-dev-audit-logs" }
      }
    }
  }
  assert {
    condition     = output.compute_mode == "SERVERLESS" && output.network_id == null && output.private_access_settings_id == null
    error_message = "serverless: no network, no private access settings"
  }
  assert {
    condition     = output.workspace_id == 2222222222222222
    error_message = "serverless workspace"
  }
}

# The workspace module directly: wiring of PrivateLink, customer-managed keys, storage role and tags.
mock_provider "databricks" {
  mock_resource "databricks_mws_vpc_endpoint" {
    defaults = { vpc_endpoint_id = "11111111-0000-0000-0000-000000000001" }
  }
  mock_resource "databricks_mws_customer_managed_keys" {
    defaults = { customer_managed_key_id = "11111111-0000-0000-0000-000000000003" }
  }
}

run "module_classic_wiring" {
  command = apply
  module {
    source = "../../../modules/aws/databricks-workspace"
  }
  variables {
    databricks_account_id  = "00000000-0000-0000-0000-000000000000"
    workspace_name         = "dbw-pure-dev"
    region                 = "eu-central-1"
    cross_account_role_arn = "arn:aws:iam::222222222222:role/pure-dev-databricks-cross-account"
    root_bucket            = "pure-dev-dbw-root"
    storage_role_arn       = "arn:aws:iam::222222222222:role/pure-dev-databricks-storage"
    vpc_id                 = "vpc-1"
    subnet_ids             = ["subnet-1", "subnet-2"]
    security_group_id      = "sg-1"
    custom_tags            = { customer = "pure" }
    privatelink = {
      rest_vpc_endpoint_id  = "vpce-0000000000000000a"
      relay_vpc_endpoint_id = "vpce-0000000000000000b"
      public_access_enabled = false
      front_end             = true
    }
    customer_managed_key = {
      key_arn          = "arn:aws:kms:eu-central-1:222222222222:key/22222222-2222-2222-2222-222222222222"
      key_alias        = "alias/pure-dev-workspace"
      managed_services = true
      storage          = true
    }
  }
  assert {
    condition     = databricks_mws_private_access_settings.this[0].private_access_level == "ENDPOINT" && databricks_mws_private_access_settings.this[0].public_access_enabled == false
    error_message = "front-end private access settings"
  }
  assert {
    condition     = one(databricks_mws_networks.this[0].vpc_endpoints).rest_api == toset(["11111111-0000-0000-0000-000000000001"])
    error_message = "network uses the registered endpoints"
  }
  assert {
    condition     = databricks_mws_customer_managed_keys.this[0].use_cases == tolist(["MANAGED_SERVICES", "STORAGE"])
    error_message = "key use cases"
  }
  assert {
    condition     = databricks_mws_workspaces.this.managed_services_customer_managed_key_id == "11111111-0000-0000-0000-000000000003" && databricks_mws_workspaces.this.storage_customer_managed_key_id == "11111111-0000-0000-0000-000000000003"
    error_message = "workspace keys"
  }
  assert {
    condition     = databricks_mws_storage_configurations.this[0].role_arn != null && databricks_mws_workspaces.this.custom_tags["customer"] == "pure" && databricks_mws_workspaces.this.compute_mode == null
    error_message = "storage role, tags, classic"
  }
}

run "module_serverless" {
  command = apply
  module {
    source = "../../../modules/aws/databricks-workspace"
  }
  variables {
    databricks_account_id = "00000000-0000-0000-0000-000000000000"
    workspace_name        = "dbw-pure-dev"
    region                = "eu-central-1"
    compute_mode          = "SERVERLESS"
    customer_managed_key = {
      key_arn = "arn:aws:kms:eu-central-1:222222222222:key/22222222-2222-2222-2222-222222222222"
    }
  }
  assert {
    condition     = databricks_mws_workspaces.this.compute_mode == "SERVERLESS" && length(databricks_mws_networks.this) == 0 && length(databricks_mws_credentials.this) == 0
    error_message = "serverless workspace without classic resources"
  }
  assert {
    condition     = databricks_mws_customer_managed_keys.this[0].use_cases == tolist(["MANAGED_SERVICES"])
    error_message = "serverless: managed-services key only"
  }
}
