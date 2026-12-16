# Every optional AWS feature ON (fixtures/environments/full) + the SERVERLESS variant + config validation.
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

run "classic_all_options" {
  command = apply
  variables {
    environment = "full"
  }
  assert {
    condition     = output.compute_mode == "CLASSIC" && output.vpc_id != null && length(module.vpc[0].endpoint_subnet_ids) == 2
    error_message = "classic VPC with endpoint subnets"
  }
  assert {
    condition     = output.privatelink_vpc_endpoints != null && length(module.privatelink) == 1 && length(module.vpc_endpoints) == 1
    error_message = "PrivateLink + AWS endpoints (no egress)"
  }
  assert {
    condition     = data.databricks_aws_bucket_policy.root[0].databricks_e2_account_id == "00000000-0000-0000-0000-000000000000"
    error_message = "root bucket policy is scoped to the Databricks account"
  }
  assert {
    condition     = data.aws_iam_policy_document.root[0].statement[0].sid == "PreventDbfsAccessToUnityCatalog" && output.storage_role_arn != null
    error_message = "workspace catalog role + root bucket deny on unity-catalog/"
  }
  assert {
    condition     = output.workspace_cmk != null && length(data.aws_iam_policy_document.workspace_cmk[0].statement) == 3
    error_message = "workspace CMK: managed services + storage + EBS statements"
  }
  assert {
    condition     = length(module.flow_logs) == 1 && length(module.access_logs_bucket) == 1 && output.log_delivery != null
    error_message = "flow logs, access logs, log delivery"
  }
  assert {
    condition     = output.lake_bucket_arn != null && output.kms_key_arn != null
    error_message = "lake bucket outputs"
  }
}

run "serverless" {
  command = apply
  variables {
    environment = "serverless"
  }
  assert {
    condition     = output.compute_mode == "SERVERLESS" && length(module.vpc) == 0 && length(module.cross_account_role) == 0 && length(module.root_bucket) == 0
    error_message = "serverless: no VPC, cross-account role or root bucket"
  }
  assert {
    condition     = output.vpc_id == null && output.cross_account_role_arn == null && output.root_bucket == null && output.privatelink_vpc_endpoints == null
    error_message = "serverless outputs"
  }
  assert {
    condition     = output.workspace_cmk != null && length(data.aws_iam_policy_document.workspace_cmk[0].statement) == 1 && output.lake_bucket == "pure-dev-lake"
    error_message = "serverless: managed-services key + lake"
  }
}

run "no_egress_needs_privatelink" {
  command = plan
  variables {
    environment = "no-egress-invalid"
  }
  expect_failures = [output.vpc_id]
}

run "serverless_rejects_storage_key" {
  command = plan
  variables {
    environment = "serverless-invalid"
  }
  expect_failures = [output.compute_mode]
}

# The vpc module itself rejects subnets in one AZ and netmasks outside /17-/26.
run "vpc_subnets_need_distinct_azs" {
  command = plan
  module {
    source = "../../../modules/aws/vpc"
  }
  variables {
    name            = "pure-dev"
    cidr            = "10.10.0.0/16"
    azs             = ["eu-central-1a", "eu-central-1a"]
    private_subnets = ["10.10.1.0/24", "10.10.2.0/24"]
    public_subnet   = "10.10.0.0/24"
  }
  expect_failures = [var.azs]
}

run "vpc_subnets_netmask" {
  command = plan
  module {
    source = "../../../modules/aws/vpc"
  }
  variables {
    name            = "pure-dev"
    cidr            = "10.10.0.0/16"
    azs             = ["eu-central-1a", "eu-central-1b"]
    private_subnets = ["10.10.1.0/27", "10.10.2.0/24"]
    public_subnet   = "10.10.0.0/24"
  }
  expect_failures = [var.private_subnets]
}

run "module_cross_account_restricted" {
  command = apply
  module {
    source = "../../../modules/aws/iam-cross-account-role"
  }
  variables {
    name                  = "pure-dev-databricks-cross-account"
    databricks_account_id = "00000000-0000-0000-0000-000000000000"
    policy_type           = "restricted"
    aws_account_id        = "222222222222"
    region                = "eu-central-1"
    vpc_id                = "vpc-1"
    security_group_id     = "sg-1"
  }
  assert {
    condition     = data.databricks_aws_crossaccount_policy.this.policy_type == "restricted" && data.databricks_aws_crossaccount_policy.this.vpc_id == "vpc-1"
    error_message = "restricted cross-account policy"
  }
}

run "module_bucket_hygiene" {
  command = apply
  module {
    source = "../../../modules/aws/s3-bucket"
  }
  variables {
    name                               = "pure-dev-lake"
    deny_insecure_transport            = true
    noncurrent_version_expiration_days = 30
    access_logging                     = { target_bucket = "pure-dev-s3-access-logs" }
  }
  assert {
    condition     = one(data.aws_iam_policy_document.this[0].statement[0].condition).variable == "aws:SecureTransport" && length(aws_s3_bucket_policy.this) == 1
    error_message = "deny non-TLS policy"
  }
  assert {
    condition     = length(aws_s3_bucket_lifecycle_configuration.this[0].rule) == 2 && aws_s3_bucket_logging.this[0].target_prefix == "pure-dev-lake/"
    error_message = "lifecycle + access logging"
  }
}

run "module_log_delivery_role_policy" {
  command = apply
  module {
    source = "../../../modules/aws/log-delivery"
  }
  variables {
    bucket_name           = "pure-dev-audit-logs"
    role_name             = "pure-dev-databricks-log-delivery"
    databricks_account_id = "00000000-0000-0000-0000-000000000000"
  }
  assert {
    condition     = contains(data.aws_iam_policy_document.delivery.statement[1].actions, "s3:AbortMultipartUpload") && contains(data.aws_iam_policy_document.delivery.statement[0].actions, "s3:ListBucketMultipartUploads")
    error_message = "log delivery role permissions"
  }
}
