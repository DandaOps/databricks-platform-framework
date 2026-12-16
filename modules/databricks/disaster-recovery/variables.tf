variable "account_id" {
  type = string
}
variable "name" {
  type        = string
  description = "Failover group and stable URL ID, <customer>-<primary environment>."
}
variable "workspace_set" {
  type        = string
  description = "Workspace set name (primary environment); cannot change after creation."
}
variable "primary" {
  type = object({
    region       = string
    workspace_id = string
    lake_url     = string # trailing slash
  })
}
variable "secondary" {
  type = object({
    region       = string
    workspace_id = string
    lake_url     = string # trailing slash
  })
  validation {
    condition     = endswith(var.secondary.lake_url, "/")
    error_message = "lake_url must end with /."
  }
}
variable "replicate_workspace_assets" {
  type    = bool
  default = true
}
variable "stable_url" {
  type    = bool
  default = true
  validation {
    condition     = !var.stable_url || var.replicate_workspace_assets
    error_message = "A stable URL can be attached only when replicate_workspace_assets is true."
  }
}
variable "catalogs" {
  type        = list(string)
  default     = []
  description = "Catalogs of the primary to replicate (empty = workspace assets only)."
}
variable "replica_prefix" {
  type        = string
  description = "Dedicated path in the secondary lake for replicated data, with trailing slash."
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9_-]*/$", var.replica_prefix))
    error_message = "replica_prefix: one path segment with trailing slash, e.g. replica-prod/."
  }
}
variable "primary_ncc_id" {
  type    = string
  default = null
}
variable "primary_ncc_rules" {
  type = map(object({
    resource_id = string
    group_id    = string
  }))
  default     = {}
  description = "Azure: private endpoint rules of the primary NCC to the secondary lake."
}
