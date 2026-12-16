variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "tenant_id" {
  type = string
}
variable "permission_model" {
  type        = string
  default     = "access_policy"
  description = "access_policy (required by Key Vault-backed secret scopes) | rbac."
  validation {
    condition     = contains(["access_policy", "rbac"], var.permission_model)
    error_message = "permission_model must be access_policy or rbac."
  }
}
variable "access_policies" {
  type = map(object({
    object_id               = string
    secret_permissions      = optional(list(string), [])
    key_permissions         = optional(list(string), [])
    certificate_permissions = optional(list(string), [])
  }))
  default     = {}
  description = "Static key → access policy (permission_model = access_policy)."
}
variable "role_assignments" {
  type = map(object({
    principal_id = string
    role         = string
  }))
  default     = {}
  description = "Static key → role on this vault (permission_model = rbac)."
}
variable "purge_protection_enabled" {
  type    = bool
  default = true
}
variable "public_network_access_enabled" {
  type    = bool
  default = true
}
variable "azure_databricks_sp_object_id" {
  type        = string
  default     = null
  description = "Object ID of the AzureDatabricks enterprise application in this tenant (needed for Key Vault-backed secret scopes)."
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "firewall_enabled" {
  type        = bool
  default     = false
  description = "Deny public traffic except trusted Azure services and allowed_ip_ranges (use with private endpoints)."
}
variable "allowed_ip_ranges" {
  type    = list(string)
  default = []
}
