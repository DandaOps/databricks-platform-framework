variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "virtual_network_id" {
  type = string
}
variable "zones" {
  type        = list(string)
  description = "e.g. privatelink.dfs.core.windows.net"
}
variable "tags" {
  type    = map(string)
  default = {}
}
