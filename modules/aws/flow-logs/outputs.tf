output "id" {
  value = aws_flow_log.this.id
}
output "permissions_boundary" {
  description = "Boundary of the CloudWatch delivery role (null for the s3 destination)."
  value       = one(aws_iam_role.this[*].permissions_boundary)
}
