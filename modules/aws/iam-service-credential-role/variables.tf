variable "name" {
  type = string
}
variable "aws_account_id" {
  type = string
}
variable "external_id" {
  type        = string
  description = "external_id of the databricks_credential (purpose SERVICE)."
}
variable "policy_arns" {
  type    = list(string)
  default = []
}
variable "policy_json" {
  type    = string
  default = null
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
