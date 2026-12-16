variable "name" {
  type = string
}
variable "databricks_account_id" {
  type = string
}
variable "policy_type" {
  type        = string
  default     = "customer"
  description = "customer (customer-managed VPC) or restricted (scoped to aws_account_id, region, vpc_id, security_group_id)."
  validation {
    condition     = contains(["customer", "restricted"], var.policy_type)
    error_message = "policy_type must be customer or restricted."
  }
}
variable "aws_account_id" {
  type    = string
  default = null
}
variable "region" {
  type    = string
  default = null
}
variable "vpc_id" {
  type    = string
  default = null
}
variable "security_group_id" {
  type    = string
  default = null
  validation {
    condition     = var.policy_type != "restricted" || (var.aws_account_id != null && var.region != null && var.vpc_id != null && var.security_group_id != null)
    error_message = "policy_type restricted needs aws_account_id, region, vpc_id and security_group_id."
  }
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
