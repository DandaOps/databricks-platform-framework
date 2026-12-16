variable "name" {
  type        = string
  description = "Name suffix, e.g. pure-dev."
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "vnet_cidr" {
  type = string
}
variable "public_subnet_cidr" {
  type = string
}
variable "private_subnet_cidr" {
  type = string
}
variable "private_endpoint_subnet_cidr" {
  type    = string
  default = null
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "egress_type" {
  type        = string
  default     = "nat"
  description = "Outbound path of the Databricks subnets: nat | firewall | none."
  validation {
    condition     = contains(["nat", "firewall", "none"], var.egress_type)
    error_message = "egress_type must be nat, firewall or none."
  }
}
variable "firewall_ip" {
  type        = string
  default     = null
  description = "Private IP of the firewall / NVA (egress_type = firewall)."
  validation {
    condition     = var.egress_type != "firewall" || var.firewall_ip != null
    error_message = "egress_type = firewall requires firewall_ip."
  }
}
variable "nat_idle_timeout_in_minutes" {
  type    = number
  default = 4
}
