variable "customer" {
  type = string
}
variable "environment" {
  type = string
}
variable "lake_url" {
  type        = string
  description = "Root URL with trailing slash: abfss://lake@<account>.dfs.core.windows.net/ or s3://<bucket>/"
  validation {
    condition     = endswith(var.lake_url, "/")
    error_message = "lake_url must end with /."
  }
}
variable "azure_access_connector_id" {
  type    = string
  default = null
}
variable "azure_managed_identity_id" {
  type        = string
  description = "User-assigned identity of the access connector (null for SystemAssigned)."
  default     = null
}
variable "aws_iam_role_arn" {
  type    = string
  default = null
}
variable "credential_name_when_ready" {
  type    = string
  default = null
}
variable "products" {
  type = map(object({
    bundles_application_id  = string
    reader_groups           = optional(list(string), [])
    owner                   = optional(string)          # group; must include deployer-<env> to keep managing the catalog
    predictive_optimization = optional(string)          # ENABLE | DISABLE | INHERIT
    bindings                = optional(map(string), {}) # other workspace ID → READ_ONLY | READ_WRITE
  }))
  validation {
    condition     = alltrue(flatten([for p in values(var.products) : [for m in values(p.bindings) : contains(["READ_ONLY", "READ_WRITE"], m)]]))
    error_message = "bindings values must be READ_ONLY or READ_WRITE."
  }
  validation {
    condition     = alltrue([for p in values(var.products) : p.predictive_optimization == null || contains(["ENABLE", "DISABLE", "INHERIT"], coalesce(p.predictive_optimization, "x"))])
    error_message = "predictive_optimization must be ENABLE, DISABLE or INHERIT."
  }
}
variable "bundles_catalog_privileges" {
  nullable = false
  type     = list(string)
  default = [
    "USE_CATALOG", "USE_SCHEMA", "CREATE_SCHEMA", "CREATE_TABLE", "CREATE_FUNCTION", "CREATE_VOLUME",
    "SELECT", "MODIFY", "READ_VOLUME", "WRITE_VOLUME",
  ]
}
variable "reader_privileges" {
  nullable = false
  type     = list(string)
  default  = ["USE_CATALOG", "USE_SCHEMA", "SELECT", "READ_VOLUME"]
}
variable "browse_principals" {
  nullable    = false
  type        = list(string)
  description = "Principals granted BROWSE on every product catalog (e.g. \"account users\")."
  default     = []
}
variable "lake_bindings" {
  nullable    = false
  type        = list(string)
  description = "Other workspace IDs bound (READ_WRITE) to the lake storage credential and external location."
  default     = []
}
variable "file_events" {
  nullable = false
  type     = bool
  default  = false
}
variable "azure_file_events" {
  type = object({
    resource_group  = string
    subscription_id = string
  })
  description = "Azure: resource group + subscription for the managed Azure Queue Storage of file events."
  default     = null
  validation {
    condition     = !var.file_events || var.azure_access_connector_id == null || var.azure_file_events != null
    error_message = "Azure file events need azure_file_events (resource_group, subscription_id)."
  }
}
