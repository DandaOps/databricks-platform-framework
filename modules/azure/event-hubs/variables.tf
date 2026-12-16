variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "sku" {
  type    = string
  default = "Standard"
}
variable "capacity" {
  type    = number
  default = 1
}
variable "public_network_access_enabled" {
  type        = bool
  default     = true
  description = "false with a private endpoint (privatelink.servicebus.windows.net)."
}
variable "hubs" {
  type = map(object({
    partitions     = optional(number, 2)
    retention_days = optional(number, 1)
  }))
  default = {}
}
variable "role_assignments" {
  type = map(object({
    principal_id = string
    role         = string # e.g. Azure Event Hubs Data Receiver | Azure Event Hubs Data Sender
  }))
  default     = {}
  description = "Static key → role on the namespace."
}
variable "tags" {
  type    = map(string)
  default = {}
}
