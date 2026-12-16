output "arn" {
  value = aws_iam_role.this.arn
}
# External locations validate access on creation: consume this output to wait for the role policy.
output "credential_name" {
  value      = var.ready_credential_name
  depends_on = [aws_iam_role_policy.this, aws_iam_role_policy.object_tagging, aws_iam_role_policy.replication_source]
}
output "permissions_boundary" {
  value = aws_iam_role.this.permissions_boundary
}
