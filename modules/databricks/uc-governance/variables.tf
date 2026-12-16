variable "environment" {
  type = string
}
variable "catalogs" {
  type        = map(string)
  description = "Product → catalog name <env>_<product> (unity-catalog module output: orders after the catalogs)."
}
variable "landing_schemas" {
  type        = map(string)
  description = "Product → <catalog>.landing (derived from the unity-catalog module output)."
  default     = {}
}
variable "catalog_tags" {
  type        = map(string)
  description = "Tags on every product catalog (value null = key-only tag). Per-product tags win."
  default     = {}
  nullable    = false
}
variable "products" {
  type = map(object({
    tags         = optional(map(string), {}) # catalog tags
    landing_tags = optional(map(string), {}) # tags on schema landing
    # null = off; {} = every schema. included_schemas / excluded_schemas are mutually exclusive.
    data_classification = optional(object({
      included_schemas = optional(list(string), [])
      excluded_schemas = optional(list(string), [])
      auto_tagging     = optional(map(bool), {}) # Public Preview: class tag (e.g. class.email) → on/off
    }))
    # Schema-level anomaly detection: schema (created by the product) → settings.
    anomaly_detection = optional(map(object({
      excluded_tables = optional(list(string), []) # table names in that schema
      destination_ids = optional(list(string), []) # notification destination IDs (unhealthy tables)
    })), {})
    # Public Preview: where access requests on the catalog go.
    access_requests = optional(object({
      emails = optional(list(string), [])
      url    = optional(string)
    }))
    # ABAC row filter / column mask policies on the catalog or one of its schemas.
    policies = optional(map(object({
      type          = string           # ROW_FILTER | COLUMN_MASK
      schema        = optional(string) # null = whole catalog
      to            = list(string)
      except        = optional(list(string), [])
      when          = optional(string)
      match_columns = optional(list(object({ alias = string, condition = string })), [])
      function      = string           # existing UC function <catalog>.<schema>.<function>
      on_column     = optional(string) # COLUMN_MASK: alias of a matched column
      using         = optional(list(object({ alias = optional(string), constant = optional(string) })), [])
      comment       = optional(string)
    })), {})
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([for p in values(var.products) : p.data_classification == null || (
      length(try(p.data_classification.included_schemas, [])) == 0 || length(try(p.data_classification.excluded_schemas, [])) == 0
    )])
    error_message = "data_classification: included_schemas and excluded_schemas are mutually exclusive."
  }
  validation {
    condition = alltrue(flatten([for p in values(var.products) : [for pol in values(p.policies) : [
      contains(["ROW_FILTER", "COLUMN_MASK"], pol.type),
      length(pol.to) > 0 && length(pol.to) + length(pol.except) <= 20,
      length(split(".", pol.function)) == 3,
      pol.type != "COLUMN_MASK" || pol.on_column != null,
      length(pol.match_columns) <= (pol.type == "ROW_FILTER" ? 6 : 3),
    ]]]))
    error_message = "policies: type ROW_FILTER | COLUMN_MASK, 1-20 principals, function <catalog>.<schema>.<name>, COLUMN_MASK needs on_column, at most 6 (row filter) / 3 (column mask) match_columns."
  }
  validation {
    condition = alltrue([for p in values(var.products) : p.access_requests == null || (
      length(p.access_requests.emails) <= 5 && can(regex("^https?://[!-~]+$", coalesce(p.access_requests.url, "https://x")))
    )])
    error_message = "access_requests: at most 5 emails; url must start with http:// or https:// (printable ASCII, no spaces)."
  }
  validation {
    condition     = alltrue(flatten([for p in values(var.products) : [for s in values(p.anomaly_detection) : length(s.destination_ids) <= 25]]))
    error_message = "anomaly_detection: at most 25 notification destinations per schema."
  }
}
