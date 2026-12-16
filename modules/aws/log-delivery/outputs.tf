output "bucket" {
  value = module.bucket.bucket
}
output "role_arn" {
  value = aws_iam_role.this.arn
}
output "permissions_boundary" {
  value = aws_iam_role.this.permissions_boundary
}
