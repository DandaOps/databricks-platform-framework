# general-access.yaml ON (fixture tests/general-access): General Access VPC endpoint + account URL DNS.
variables {
  config_dir = "./tests/general-access"
}

mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::222222222222:role/pure-databricks" }
  }
  mock_resource "aws_kms_key" {
    defaults = { arn = "arn:aws:kms:eu-central-1:222222222222:key/11111111-2222-3333-4444-555555555555" }
  }
  mock_resource "aws_s3_bucket" {
    defaults = { arn = "arn:aws:s3:::pure-dev-bucket" }
  }
  mock_resource "aws_cloudwatch_log_group" {
    defaults = { arn = "arn:aws:logs:eu-central-1:222222222222:log-group:/aws/vpc/flow-logs/pure-dev" }
  }
  mock_resource "aws_vpc_endpoint" {
    defaults = { dns_entry = [{ dns_name = "vpce-0000-general-access.vpce-svc-0000.eu-central-1.vpce.amazonaws.com", hosted_zone_id = "Z273ZU8SZ5RJPC" }] }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }
}

mock_provider "databricks" {
  mock_data "databricks_aws_assume_role_policy" {
    defaults = { json = "{}" }
  }
  mock_data "databricks_aws_crossaccount_policy" {
    defaults = { json = "{}" }
  }
  mock_data "databricks_aws_bucket_policy" {
    defaults = { json = "{}" }
  }
  mock_data "databricks_aws_unity_catalog_assume_role_policy" {
    defaults = { json = "{}" }
  }
}

override_data {
  target = data.aws_caller_identity.current
  values = { account_id = "222222222222" }
}

run "general_access_endpoint" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = output.general_access_endpoint.vpc_endpoint_id != null && length(module.privatelink) == 1
    error_message = "General Access VPC endpoint next to the back-end PrivateLink endpoints"
  }
}

run "template_has_no_general_access" {
  command = apply
  variables {
    config_dir  = "../../../examples/aws"
    environment = "prod"
  }
  override_data {
    target = data.aws_caller_identity.current
    values = { account_id = "333333333333" }
  }
  assert {
    condition     = output.general_access_endpoint == null && length(module.general_access) == 0
    error_message = "off by default"
  }
}
