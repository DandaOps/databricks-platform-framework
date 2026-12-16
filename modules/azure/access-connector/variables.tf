variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "storage_accounts" {
  type        = map(string)
  description = "Static key → storage account ID (Blob Data Contributor)."
  default     = {}
}
variable "identity_type" {
  type    = string
  default = "SystemAssigned"
  validation {
    condition     = contains(["SystemAssigned", "UserAssigned"], var.identity_type)
    error_message = "identity_type must be SystemAssigned or UserAssigned."
  }
}
variable "role_assignments" {
  type = map(object({
    scope = string
    role  = string
  }))
  default     = {}
  description = "Static key → extra role for the connector identity."
}
variable "tags" {
  type    = map(string)
  default = {}
}
