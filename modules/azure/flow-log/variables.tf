variable "name" {
  type = string
}
variable "location" {
  type        = string
  description = "VNet region (the storage account must be in the same region)."
}
variable "target_resource_id" {
  type        = string
  description = "Virtual network ID."
}
variable "storage_account_id" {
  type        = string
  description = "Standard (not premium) storage account in the VNet region."
}
variable "network_watcher_name" {
  type    = string
  default = null
}
variable "network_watcher_resource_group_name" {
  type    = string
  default = "NetworkWatcherRG"
}
variable "create_network_watcher" {
  type    = bool
  default = false
}
variable "retention_days" {
  type    = number
  default = 30
}
variable "traffic_analytics" {
  type = object({
    workspace_id          = string # Log Analytics workspace (customer) ID
    workspace_region      = string
    workspace_resource_id = string
  })
  default = null
}
variable "tags" {
  type    = map(string)
  default = {}
}
