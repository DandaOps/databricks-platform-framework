variable "name" {
  type = string
}
variable "aws_account_id" {
  type = string
}
variable "databricks_account_id" {
  type = string
}
variable "bucket_name" {
  type        = string
  description = "Workspace root bucket."
}
variable "kms_key_arns" {
  type        = list(string)
  default     = []
  description = "KMS keys used on the bucket objects (empty: no KMS statement)."
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "permissions_boundary" {
  type        = string
  default     = null
  description = "Permissions boundary ARN of the role (<customer>-deployer-<env>-boundary, created by the bootstrap)."
}
