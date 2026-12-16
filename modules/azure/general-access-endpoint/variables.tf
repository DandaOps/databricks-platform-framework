variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "subnet_id" {
  type = string
}
variable "virtual_network_id" {
  type = string
}
variable "private_link_service_id" {
  type        = string
  description = "Regional general_access Private Link Service of Azure Databricks (docs: resources/ip-domain-region)."
  validation {
    condition     = can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/privateLinkServices/[^/]+$", var.private_link_service_id))
    error_message = "private_link_service_id must be a Private Link Service resource ID."
  }
}
variable "account_host" {
  type        = string
  default     = null
  description = "Account-level URL host, <name>.azuredatabricks.net (private DNS zone; null = DNS managed elsewhere)."
  validation {
    condition     = var.account_host == null || can(regex("^[a-z0-9][a-z0-9-]*\\.azuredatabricks\\.net$", coalesce(var.account_host, "x")))
    error_message = "account_host must be <name>.azuredatabricks.net."
  }
}
variable "tags" {
  type    = map(string)
  default = {}
}
