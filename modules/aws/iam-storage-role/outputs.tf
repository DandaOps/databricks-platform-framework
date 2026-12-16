# Consumers (storage configuration) wait for the role policy.
output "arn" {
  value      = aws_iam_role.this.arn
  depends_on = [aws_iam_role_policy.this]
}
output "permissions_boundary" {
  value = aws_iam_role.this.permissions_boundary
}
