variable "account_id" {
  type = string
}

variable "group_filters" {
  type = map(object({
    prefix      = optional(string) # display name starts with (case-sensitive)
    regex       = optional(string) # RE2, whole display name, max 255 characters
    external_id = optional(string) # group ID in the IdP (not the Databricks ID)
  }))
  default     = {}
  description = "Filter ID → exactly one of prefix, regex, external_id. A change replaces the filter."
  validation {
    condition = alltrue([for k, f in var.group_filters : (
      !strcontains(k, "/") && length([for v in [f.prefix, f.regex, f.external_id] : v if v != null]) == 1 &&
      length(coalesce(f.regex, "x")) <= 255
    )])
    error_message = "group_filters: set exactly one of prefix, regex (max 255 characters), external_id; keys must not contain /."
  }
}
