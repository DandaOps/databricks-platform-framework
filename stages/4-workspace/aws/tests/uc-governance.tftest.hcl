# Unity Catalog governance options (fixture tests/uc-governance): prod = metastore governance environment.
variables {
  config_dir         = "tests/uc-governance"
  connection_secrets = { mcp_tickets = { bearer_token = "not-a-secret" } } # gitleaks:allow (test dummy)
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
      groups     = { "platform-admins" = "111", "data-engineers" = "222", "data-analysts" = "333" }
      metastores = { "pure-eu-central-1" = "12345678-aaaa-bbbb-cccc-1234567890ab" }
      deployers  = {}
      bundles = {
        "sales-dev"  = { id = "9100000000000002", application_id = "b0000000-0000-0000-0000-000000000002" }
        "sales-test" = { id = "9100000000000003", application_id = "b0000000-0000-0000-0000-000000000003" }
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

run "prod_governance" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition = toset(module.uc_governance.tag_assignments) == toset([
      "sales/catalog/sensitivity", "sales/catalog/finance", "sales/catalog/cost_center", "sales/landing/sensitivity", "ml/catalog/cost_center",
    ])
    error_message = "catalog tags (shared + per product) and landing schema tags"
  }
  assert {
    condition = alltrue([
      module.uc_governance.tag_assignments != null,
      module.uc_governance.data_classification == { sales = "catalogs/prod_sales" },
      length(module.uc_governance.data_classification) == 1,
    ])
    error_message = "data classification only where configured"
  }
  assert {
    condition     = toset(module.uc_governance.monitored_schemas) == toset(["sales/gold", "sales/silver"])
    error_message = "schema-level anomaly detection on the listed product schemas"
  }
  assert {
    condition = (
      module.uc_governance.policies == { "sales/mask-pii" = "POLICY_TYPE_COLUMN_MASK CATALOG:prod_sales", "sales/eu-rows" = "POLICY_TYPE_ROW_FILTER SCHEMA:prod_sales.gold" }
    )
    error_message = "ABAC policies on catalog and schema"
  }
  assert {
    condition     = module.uc_governance.access_requests == ["sales"]
    error_message = "access request destinations on the sales catalog"
  }
  assert {
    condition     = toset(keys(module.domains.domains)) == toset(["finance", "finance/tax"])
    error_message = "domain + subdomain in the governance environment"
  }
  assert {
    condition     = module.federation.connections == { mcp_tickets = "prod_sales.landing.mcp_tickets" }
    error_message = "schema-level MCP connection in the product's landing schema"
  }
  assert {
    condition     = module.workspace_access.sql_access_service_principals == ["sales"]
    error_message = "Databricks SQL entitlement for bundles-sales (Genie spaces)"
  }
  assert {
    condition     = module.received_shares.catalogs == { partner_sales = "prod_partner_sales" }
    error_message = "catalog from a received share"
  }
}

run "dev_domains_ignored" {
  command = apply
  variables {
    environment = "dev"
  }
  expect_failures = [check.domains_in_governance_env]
  assert {
    condition     = length(module.domains.domains) == 0 && module.received_shares.catalogs == { partner_sales = "dev_partner_sales" }
    error_message = "domains only in the governance environment; received shares in every environment"
  }
}

run "test_invalid" {
  command = plan
  variables {
    environment = "test"
  }
  expect_failures = [check.governed_tag_values, check.catalog_names_unique]
}
