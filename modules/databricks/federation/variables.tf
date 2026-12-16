variable "environment" {
  type = string
}
variable "connections" {
  type = map(object({
    type                   = string
    options                = map(string)
    secret_options_version = optional(number)
    comment                = optional(string)
    users                  = optional(list(string), []) # USE_CONNECTION
    product                = optional(string)           # set = schema-level connection in <env>_<product>.<schema>
    schema                 = optional(string, "landing")
    bundles_application_id = optional(string) # bundles-<product>-<env>: USE_CONNECTION
    foreign_catalogs = optional(map(object({
      options       = map(string) # e.g. { database = "crm" }
      reader_groups = optional(list(string), [])
      products      = optional(map(string), {}) # product → bundles application ID
    })), {})
  }))
  default = {}
  validation {
    condition     = alltrue([for c in values(var.connections) : c.product == null || (c.bundles_application_id != null && length(c.foreign_catalogs) == 0)])
    error_message = "Schema-level connections (product set) need bundles_application_id and have no foreign catalogs."
  }
}
variable "secret_options" {
  type        = map(map(string))
  description = "Connection name → sensitive options (e.g. user, password), sent write-only."
  default     = {}
  sensitive   = true
  ephemeral   = true
}
