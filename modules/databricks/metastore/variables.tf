variable "metastores" {
  type = map(object({
    region = string
    delta_sharing = optional(object({
      scope                  = optional(string) # INTERNAL | INTERNAL_AND_EXTERNAL
      token_lifetime_seconds = optional(number)
      organization_name      = optional(string)
    }))
  }))
  validation {
    condition     = alltrue([for m in values(var.metastores) : try(m.delta_sharing.scope, null) == null || contains(["INTERNAL", "INTERNAL_AND_EXTERNAL"], try(m.delta_sharing.scope, ""))])
    error_message = "delta_sharing.scope must be INTERNAL or INTERNAL_AND_EXTERNAL."
  }
}
variable "owner_group" {
  type        = string
  description = "Databricks recommends a group as metastore admin."
}
