variable "alias" {
  type = string
}
variable "description" {
  type    = string
  default = "Databricks lake encryption"
}
variable "additional_policy_json" {
  type        = string
  default     = null
  description = "Optional IAM policy JSON merged into the key policy (account root keeps kms:*)."
}
variable "tags" {
  type    = map(string)
  default = {}
}
