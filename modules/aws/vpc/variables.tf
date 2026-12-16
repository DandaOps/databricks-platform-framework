variable "name" {
  type = string
}
variable "cidr" {
  type = string
}
variable "azs" {
  type        = list(string)
  description = "One availability zone per private subnet (same order), all different."
  validation {
    condition     = length(var.azs) >= 2 && length(distinct(var.azs)) == length(var.azs)
    error_message = "Databricks needs at least two different availability zones."
  }
}
variable "private_subnets" {
  type        = list(string)
  description = "At least two, one per AZ, netmask /17 to /26 (Databricks requirement)."
  validation {
    condition     = length(var.private_subnets) >= 2
    error_message = "Databricks needs at least two private subnets in different availability zones."
  }
  validation {
    condition     = alltrue([for s in var.private_subnets : can(cidrnetmask(s)) && tonumber(split("/", s)[1]) >= 17 && tonumber(split("/", s)[1]) <= 26])
    error_message = "Each Databricks subnet needs a netmask between /17 and /26."
  }
  validation {
    condition     = length(var.private_subnets) == length(var.azs)
    error_message = "Give exactly one availability zone per private subnet (each subnet in a different AZ)."
  }
}
variable "endpoint_subnets" {
  type        = list(string)
  default     = []
  description = "Optional dedicated subnets for PrivateLink endpoints (placed in azs[i])."
  validation {
    condition     = length(var.endpoint_subnets) <= length(var.azs) && alltrue([for s in var.endpoint_subnets : can(cidrnetmask(s))])
    error_message = "Endpoint subnets must be valid CIDRs, at most one per availability zone."
  }
}
variable "nat_gateway" {
  type    = bool
  default = true
}
variable "public_subnet" {
  type    = string
  default = null
}
variable "lock_default_security_group" {
  type    = bool
  default = true
}
variable "tags" {
  type    = map(string)
  default = {}
}
