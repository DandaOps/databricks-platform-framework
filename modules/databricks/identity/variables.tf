variable "groups" {
  type    = list(string)
  default = []
}
variable "metastore_admins_group" {
  type    = string
  default = "metastore-admins"
}
variable "service_principals" {
  type    = list(string)
  default = []
}
variable "deployers" {
  type        = list(string)
  description = "Identity IDs: account + environments."
  validation {
    condition     = contains(var.deployers, "account")
    error_message = "deployers must contain \"account\"."
  }
}
variable "bundles" {
  type        = list(string)
  description = "<product>-<env> keys."
  default     = []
}
