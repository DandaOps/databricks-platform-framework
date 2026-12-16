variable "databricks_account_id" {
  type = string
}
variable "workspace_name" {
  type = string
}
variable "region" {
  type = string
}
variable "pricing_tier" {
  type    = string
  default = "ENTERPRISE"
}
variable "compute_mode" {
  type        = string
  default     = "CLASSIC"
  description = "CLASSIC (customer-managed VPC, root bucket, cross-account role) or SERVERLESS (none of them)."
  validation {
    condition     = contains(["CLASSIC", "SERVERLESS"], var.compute_mode)
    error_message = "compute_mode must be CLASSIC or SERVERLESS."
  }
}
# Classic only (null for SERVERLESS).
variable "cross_account_role_arn" {
  type    = string
  default = null
}
variable "root_bucket" {
  type    = string
  default = null
}
variable "storage_role_arn" {
  type        = string
  default     = null
  description = "Optional storage configuration role (workspace catalog on the root bucket)."
}
variable "vpc_id" {
  type    = string
  default = null
}
variable "subnet_ids" {
  type    = list(string)
  default = null
}
variable "security_group_id" {
  type    = string
  default = null
}
# Optional features: null disables. Decide null-ness from static configuration (it drives count).
variable "privatelink" {
  type = object({
    rest_vpc_endpoint_id  = string # AWS VPC endpoint IDs (vpce-…)
    relay_vpc_endpoint_id = string
    public_access_enabled = optional(bool, true)
    front_end             = optional(bool, false)
  })
  default = null
}
variable "customer_managed_key" {
  type = object({
    key_arn          = string
    key_alias        = optional(string)
    managed_services = optional(bool, true)
    storage          = optional(bool, false)
  })
  default = null
  validation {
    condition     = var.customer_managed_key == null ? true : var.customer_managed_key.managed_services || var.customer_managed_key.storage
    error_message = "customer_managed_key needs managed_services and/or storage."
  }
}
variable "custom_tags" {
  type        = map(string)
  default     = {}
  description = "Workspace tags, also applied to its clusters."
}
variable "log_delivery" {
  type = object({
    role_arn = string
    bucket   = string
  })
  default = null
}
