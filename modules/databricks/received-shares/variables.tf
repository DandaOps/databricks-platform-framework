variable "environment" {
  type = string
}
variable "catalogs" {
  type = map(object({
    provider      = string # provider object (created automatically for Databricks-to-Databricks sharing)
    share         = string
    reader_groups = optional(list(string), [])
    products      = optional(map(string), {}) # product → bundles application ID
    comment       = optional(string)
  }))
  description = "Catalog <env>_<key> → share received from another Databricks metastore."
  default     = {}
  nullable    = false
}
