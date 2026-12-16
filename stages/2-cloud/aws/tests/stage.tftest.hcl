variables {
  config_dir = "../../../examples/aws"
}

mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::333333333333:role/pure-databricks" }
  }
  mock_resource "aws_kms_key" {
    defaults = { arn = "arn:aws:kms:eu-central-1:333333333333:key/11111111-2222-3333-4444-555555555555" }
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
}

run "prod_all_features" {
  command = apply
  variables {
    environment = "prod"
  }
  override_data {
    target = data.aws_caller_identity.current
    values = { account_id = "333333333333" }
  }
  assert {
    condition     = length(output.subnet_ids) == 2 && output.root_bucket == "pure-prod-dbw-root"
    error_message = "network/storage"
  }
  assert {
    condition     = output.kms_key_arn != null && output.log_delivery != null && length(module.vpc_endpoints) == 1
    error_message = "prod features"
  }
  assert {
    condition     = module.vpc[0].security_group_id != null
    error_message = "security group"
  }
}

run "dev_minimal" {
  command = apply
  variables {
    environment = "dev"
  }
  override_data {
    target = data.aws_caller_identity.current
    values = { account_id = "222222222222" }
  }
  assert {
    condition     = output.kms_key_arn == null && output.log_delivery == null
    error_message = "dev: kms and log delivery off"
  }
}

run "wrong_aws_account_is_reported" {
  command = plan
  variables {
    environment = "dev"
  }
  override_data {
    target = data.aws_caller_identity.current
    values = { account_id = "999999999999" }
  }
  expect_failures = [check.aws_account]
}
