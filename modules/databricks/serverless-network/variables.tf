variable "name" {
  type        = string
  description = "NCC name, <customer>-<env>."
}
variable "region" {
  type = string
}
variable "workspace_id" {
  type = number
}
variable "ncc" {
  type    = bool
  default = false
}
variable "private_endpoint_rules" {
  type = map(object({
    resource_id      = optional(string) # Azure resource ID
    group_id         = optional(string) # Azure sub-resource: dfs | blob | ...
    endpoint_service = optional(string) # AWS, e.g. com.amazonaws.<region>.s3
    resource_names   = optional(list(string))
  }))
  default = {}
}
variable "network_policy_id" {
  type    = string
  default = null
}
