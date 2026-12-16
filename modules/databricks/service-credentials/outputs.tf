output "names" {
  value = { for k, c in databricks_credential.this : k => c.name }
}
# AWS: the IAM role trust policy needs this external ID (role ARN is built by name, no cycle).
output "external_ids" {
  value = { for k, c in databricks_credential.this : k => try(c.aws_iam_role[0].external_id, null) }
}
