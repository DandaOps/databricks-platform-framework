# Every stage-4 option switched on (fixture tests/all-options): prod = metastore governance environment.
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

run "prod_all_options" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = output.cluster_policies["sales"] == "bundles-sales" && output.interactive_policies == { sales = "interactive-sales" }
    error_message = "jobs policy for every product, interactive only where enabled"
  }
  assert {
    condition = alltrue([
      module.compute.policy_rules["bundles-sales"].cluster_type.value == "job",
      can(regex(module.compute.policy_rules["bundles-sales"].spark_version.pattern, "15.4.x-cpu-ml-scala2.12")),
      !can(regex(module.compute.policy_rules["bundles-sales"].spark_version.pattern, "12.2.x-scala2.12")),
      module.compute.policy_rules["bundles-sales"].num_workers.minValue == 0,
      module.compute.policy_rules["bundles-sales"].node_type_id.isOptional,
      module.compute.policy_rules["bundles-sales"]["spark_conf.spark.hadoop.fs.s3a.endpoint"].value == "https://s3.eu-central-1.amazonaws.com",
      module.compute.policy_rules["interactive-sales"]["spark_conf.spark.hadoop.fs.s3a.stsAssumeRole.stsEndpoint"].value == "https://sts.eu-central-1.amazonaws.com",
    ])
    error_message = "jobs policy rules incl. regional endpoints"
  }
  assert {
    condition     = output.service_credentials == { events = "svc-pure-prod-events" } && module.service_credential_roles["events"].name == "pure-prod-svc-events"
    error_message = "service credential + IAM role by name"
  }
  assert {
    condition     = output.foreign_catalogs == { crm = "prod_crm" } && jsonencode(output.shares) == jsonencode(["sales-gold"])
    error_message = "foreign catalog, share"
  }
  assert {
    condition     = module.workspace_settings.compliance_security_profile && module.workspace_settings.legacy_access_disabled
    error_message = "compliance profile + legacy settings"
  }
  assert {
    condition     = toset(module.security.secret_acls) == toset(["pure-prod/data-engineers", "pure-prod/sales"]) && module.unity_catalog.file_events
    error_message = "secret ACLs; managed SQS file events"
  }
  assert {
    condition     = output.notification_destinations["platform-alerts"] != null && length(module.workspace_catalog) == 1
    error_message = "notification destination, workspace catalog lock"
  }
}

run "template_defaults" {
  command = apply
  variables {
    config_dir  = "../../../examples/aws"
    environment = "dev"
  }
  assert {
    condition     = length(output.interactive_policies) == 0 && jsonencode(keys(output.warehouse_ids)) == jsonencode(["wh-shared"])
    error_message = "template defaults: jobs policy only, wh-shared"
  }
  assert {
    condition     = !module.workspace_settings.compliance_security_profile && length(output.service_credentials) == 0
    error_message = "compliance off by default"
  }
}
