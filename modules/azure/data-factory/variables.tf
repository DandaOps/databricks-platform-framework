variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "lake_storage_account_id" {
  type = string
}
variable "public_network_enabled" {
  type    = bool
  default = true
}
variable "managed_virtual_network_enabled" {
  type    = bool
  default = false
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "integration_runtime_ttl_minutes" {
  type    = number
  default = 10
}
variable "managed_private_endpoints" {
  type = map(object({
    target_resource_id = string
    subresource        = string
  }))
  default     = {}
  description = "Static name → target (needs managed_virtual_network_enabled)."
  validation {
    condition     = length(var.managed_private_endpoints) == 0 || var.managed_virtual_network_enabled
    error_message = "managed_private_endpoints require managed_virtual_network_enabled."
  }
}
variable "databricks_linked_service_enabled" {
  type    = bool
  default = false
}
variable "databricks_linked_service" {
  type = object({
    workspace_resource_id = string
    workspace_url         = string # https://adb-<id>.<n>.azuredatabricks.net
    existing_cluster_id   = optional(string)
    cluster_version       = optional(string, "17.3.x-scala2.13")
    node_type             = optional(string, "Standard_D4ds_v5")
    max_workers           = optional(number, 2)
  })
  default = null
  validation {
    condition     = !var.databricks_linked_service_enabled || var.databricks_linked_service != null
    error_message = "databricks_linked_service_enabled requires databricks_linked_service."
  }
}
