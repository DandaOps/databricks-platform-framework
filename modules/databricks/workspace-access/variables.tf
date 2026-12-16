variable "groups" {
  type        = map(string)
  description = "Account group name → ADMIN | USER."
  default     = {}
  validation {
    condition     = alltrue([for p in values(var.groups) : contains(["ADMIN", "USER"], p)])
    error_message = "Workspace permission must be ADMIN or USER."
  }
}
variable "service_principals" {
  type        = map(string)
  description = "Key → application ID (assigned as USER)."
  default     = {}
}
variable "entitlements" {
  type = map(object({
    workspace_access           = optional(bool, false)
    workspace_consume          = optional(bool, false)
    databricks_sql_access      = optional(bool, false)
    allow_cluster_create       = optional(bool, false)
    allow_instance_pool_create = optional(bool, false)
  }))
  description = "Account group name → workspace entitlements (default: unchanged)."
  default     = {}
  validation {
    condition     = alltrue([for e in values(var.entitlements) : !(e.workspace_consume && (e.workspace_access || e.databricks_sql_access))])
    error_message = "workspace_consume cannot be combined with workspace_access or databricks_sql_access."
  }
}
variable "group_ids" {
  type        = map(string)
  description = "Account group name → ID (1-account output)."
  default     = {}
}
variable "sql_access_service_principals" {
  type        = map(string)
  description = "Key → service principal ID (SCIM) that gets the Databricks SQL entitlement."
  default     = {}
}
