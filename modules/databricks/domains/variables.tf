variable "domains" {
  type = map(object({
    subtitle            = optional(string)
    description         = optional(string)
    draft               = optional(bool)
    icon                = optional(object({ name = optional(string), color = optional(string) }))
    business_owner_ids  = optional(list(number), []) # principal IDs (groups, users, service principals)
    technical_owner_ids = optional(list(number), [])
  }))
  description = "Governed tag key → domain. \"<parent>/<name>\" = subdomain of the domain <parent> (one level)."
  default     = {}
  nullable    = false
  validation {
    condition = alltrue([for k in keys(var.domains) : length(split("/", k)) <= 2 && (
      !strcontains(k, "/") || contains(keys(var.domains), split("/", k)[0])
    )])
    error_message = "domains: subdomain keys are <parent>/<name> with <parent> defined as a top-level domain (one level)."
  }
  validation {
    condition     = alltrue([for d in values(var.domains) : (d.subtitle == null || length(d.subtitle) <= 280) && (d.description == null || length(d.description) <= 4096)])
    error_message = "domains: subtitle max 280, description max 4096 characters."
  }
}
