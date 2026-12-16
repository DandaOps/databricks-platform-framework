variable "account_id" {
  type = string
}
variable "name" {
  type = string
  validation {
    condition     = can(regex("^[a-z]([a-z0-9-]{0,61}[a-z0-9])?$", var.name))
    error_message = "Endpoint display name: RFC-1034 (letters, digits, hyphens; max 63)."
  }
}
variable "region" {
  type = string
}
variable "azure_private_endpoint" {
  type = object({
    name          = string
    resource_guid = string # properties.resourceGuid of the private endpoint
  })
  default = null
}
variable "aws_vpc_endpoint_id" {
  type    = string
  default = null
  validation {
    condition     = (var.aws_vpc_endpoint_id == null) != (var.azure_private_endpoint == null)
    error_message = "Set exactly one of azure_private_endpoint or aws_vpc_endpoint_id."
  }
}
