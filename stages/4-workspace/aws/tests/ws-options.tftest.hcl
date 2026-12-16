# Workspace settings v2, restricted sharing groups, base environments, SQL global config (fixture tests/ws-options).
variables {
  config_dir         = "tests/ws-options"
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


run "workspace_options" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition = alltrue([
      length(module.ws_settings.settings_v2) == 7,
      module.ws_settings.settings_v2["llm_proxy_partner_powered"] == ["boolean_val"],
      module.ws_settings.settings_v2["spark_connect_query_timeout"] == ["integer_val"],
      module.ws_settings.settings_v2["customerApprovedWSLoginExpirationTime"] == ["string_val"],
      module.ws_settings.settings_v2["workspace_label"] == ["workspace_label"],
      module.ws_settings.settings_v2["repo_allowlist_permission"] == ["repo_allowlist_permission"],
      module.ws_settings.settings_v2["allowedAppsUserApiScopes"] == ["allowed_apps_user_api_scopes"],
      module.ws_settings.settings_v2["operationalEmailCustomRecipient"] == ["operational_email_custom_recipient"],
    ])
    error_message = "settings_v2: the YAML type selects the value field"
  }
  assert {
    condition     = module.ws_settings.restricted_sharing_groups == ["data-engineers"]
    error_message = "restricted sharing for the listed account groups"
  }
  assert {
    condition = alltrue([
      keys(module.ws_compute.base_environments) == ["analytics-cpu", "training-gpu"],
      module.ws_compute.default_base_environment.cpu == module.ws_compute.base_environments["analytics-cpu"],
      module.ws_compute.default_base_environment.gpu == null,
    ])
    error_message = "base environments with the CPU default"
  }
  assert {
    condition     = module.ws_compute.sql_global_config.security_policy == "DATA_ACCESS_CONTROL" && module.ws_compute.sql_global_config.sql_config_params == tomap({ ANSI_MODE = "true", TIMEZONE = "UTC" })
    error_message = "SQL global config: security policy and string parameters"
  }
  assert {
    condition     = length(module.ws_compute.policy_names) + length(module.ws_compute.instance_pool_ids) + length(module.ws_compute.warehouse_ids) == 0
    error_message = "the second compute instance creates no policy, pool or warehouse"
  }
}

run "template_defaults_off" {
  command = apply
  variables {
    config_dir  = "../../../examples/aws"
    environment = "dev"
  }
  assert {
    condition = alltrue([
      length(module.ws_settings.settings_v2) == 0, length(module.ws_settings.restricted_sharing_groups) == 0,
      length(module.ws_compute.base_environments) == 0, module.ws_compute.default_base_environment == null,
      module.ws_compute.sql_global_config == null,
    ])
    error_message = "template: settings v2, sharing restrictions, base environments and SQL global config are opt-in"
  }
}
