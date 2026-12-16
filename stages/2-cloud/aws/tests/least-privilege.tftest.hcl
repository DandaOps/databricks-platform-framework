# Every IAM role of stage 2 is <customer>-<env>-* with the bootstrap permissions boundary (all options ON).
variables {
  config_dir = "./tests/fixtures"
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

run "roles_have_permissions_boundary" {
  command = apply
  variables {
    environment = "full"
  }
  assert {
    condition = alltrue([
      module.cross_account_role[0].permissions_boundary == "arn:aws:iam::222222222222:policy/pure-deployer-full-boundary",
      module.storage_role[0].permissions_boundary == "arn:aws:iam::222222222222:policy/pure-deployer-full-boundary",
      module.log_delivery[0].permissions_boundary == "arn:aws:iam::222222222222:policy/pure-deployer-full-boundary",
      module.flow_logs[0].permissions_boundary == "arn:aws:iam::222222222222:policy/pure-deployer-full-boundary",
    ])
    error_message = "cross-account, storage, log-delivery and flow-logs roles carry the boundary"
  }
  assert {
    condition     = startswith(module.cross_account_role[0].name, "pure-full-") && startswith(local.storage_role_name, "pure-full-") && startswith(local.name, "pure-full")
    error_message = "role names are <customer>-<env>-*"
  }
}

# Stage 2 is planned by reader-<env> and applied by deployer-<env> from the saved plan: no policy may use
# the caller's ARN. The key policy names the account root (account ID from the caller, same account).
run "key_policy_does_not_name_the_caller" {
  command = apply
  module {
    source = "../../../modules/aws/kms-key"
  }
  variables {
    alias = "pure-full-lake"
  }
  override_data {
    target = data.aws_caller_identity.current
    values = { account_id = "222222222222", arn = "arn:aws:sts::222222222222:assumed-role/pure-reader-full/gha" }
  }
  assert {
    condition     = jsonencode([for s in data.aws_iam_policy_document.this.statement : [for p in s.principals : p.identifiers]]) == jsonencode([[["arn:aws:iam::222222222222:root"]]])
    error_message = "key administration principal is the account root, not the planning identity"
  }
}
