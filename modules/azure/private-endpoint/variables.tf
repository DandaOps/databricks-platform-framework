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
variable "resource_id" {
  type = string
}
variable "subresource" {
  type        = string
  description = "dfs | blob | vault | databricks_ui_api | browser_authentication | namespace"
}
variable "private_dns_zone_id" {
  type = string
}
variable "tags" {
  type    = map(string)
  default = {}
}
