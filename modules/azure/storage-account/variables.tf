variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "replication" {
  type    = string
  default = "ZRS"
}
variable "hns_enabled" {
  type        = bool
  default     = true
  description = "ADLS Gen2 hierarchical namespace."
}
variable "containers" {
  type    = list(string)
  default = []
}
variable "public_network_access_enabled" {
  type    = bool
  default = true
}
variable "network_rules" {
  type = object({
    bypass              = optional(list(string), ["AzureServices"])
    ip_rules            = optional(list(string), [])
    resource_access_ids = optional(list(string), []) # resource instance rules, e.g. the Databricks access connector
  })
  default     = null
  description = "null = open public endpoint; set = deny by default except the listed bypasses, IPs and resource instances."
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "infrastructure_encryption_enabled" {
  type        = bool
  default     = false
  description = "Double encryption at rest. ForceNew: changing it recreates the storage account."
}
variable "blob_delete_retention_days" {
  type        = number
  default     = null
  description = "Blob soft delete retention (1-365 days); null = off."
}
variable "container_delete_retention_days" {
  type        = number
  default     = null
  description = "Container soft delete retention (1-365 days); null = off."
}
variable "lifecycle_rules" {
  type = map(object({
    prefixes          = list(string)
    cool_after_days   = optional(number)
    cold_after_days   = optional(number)
    delete_after_days = optional(number)
  }))
  default     = {}
  description = "Rule name → path prefixes (<container>/<path>) and days since last modification."
}
