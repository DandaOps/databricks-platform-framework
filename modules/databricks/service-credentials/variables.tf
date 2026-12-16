variable "prefix" {
  type        = string
  description = "<customer>-<env>; credential names are svc-<prefix>-<name> (metastore-wide)."
}
variable "credentials" {
  type = map(object({
    azure_access_connector_id = optional(string)
    azure_managed_identity_id = optional(string) # user-assigned identity of the connector
    aws_iam_role_arn          = optional(string)
    comment                   = optional(string)
    products                  = optional(map(string), {}) # product → bundles application ID
  }))
  default = {}
  validation {
    condition     = alltrue([for c in values(var.credentials) : (c.azure_access_connector_id == null) != (c.aws_iam_role_arn == null)])
    error_message = "Each service credential needs exactly one of azure_access_connector_id or aws_iam_role_arn."
  }
}
