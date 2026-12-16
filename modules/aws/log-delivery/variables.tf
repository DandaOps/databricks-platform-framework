variable "bucket_name" {
  type = string
}
variable "role_name" {
  type = string
}
variable "databricks_account_id" {
  type = string
}
variable "deny_insecure_transport" {
  type    = bool
  default = false
}
variable "access_logging" {
  type = object({
    target_bucket = string
    target_prefix = optional(string)
  })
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
