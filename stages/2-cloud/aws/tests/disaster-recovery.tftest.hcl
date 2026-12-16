# disaster-recovery.yaml ON (fixture tests/disaster-recovery): partner role reads the lake bucket + key.
variables {
  config_dir = "./tests/disaster-recovery"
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

run "partner_reads_lake" {
  command = apply
  variables {
    environment = "prod"
  }
  assert {
    condition     = output.disaster_recovery_partner_role_arn == "arn:aws:iam::555555555555:role/pure-dr-unity-catalog"
    error_message = "deterministic partner role ARN"
  }
  assert {
    condition     = length(data.aws_iam_policy_document.lake_dr) == 1 && length(data.aws_iam_policy_document.lake_key_dr) == 1
    error_message = "lake bucket policy + key policy statements for the partner role"
  }
  assert {
    condition     = jsonencode(one(data.aws_iam_policy_document.lake_dr[0].statement[1].condition).values) == jsonencode(["arn:aws:iam::555555555555:role/pure-dr-unity-catalog"])
    error_message = "partner account root narrowed to the partner role"
  }
}

run "template_has_no_dr_storage" {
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
    condition     = output.disaster_recovery_partner_role_arn == null && length(data.aws_iam_policy_document.lake_dr) == 0
    error_message = "off by default"
  }
}
