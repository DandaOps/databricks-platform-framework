variable "account_id" {
  type = string
}
variable "tag_policies" {
  type = map(object({
    id        = string       # databricks_tag_policy id
    assigners = list(string) # principals: servicePrincipals/<application_id> | groups/<name> | users/<name>
    managers  = optional(list(string), [])
  }))
  description = "Governed tag key → who may assign (and manage) it. Authoritative per tag policy."
  default     = {}
  nullable    = false
  validation {
    condition     = alltrue([for t in values(var.tag_policies) : length(t.assigners) > 0])
    error_message = "tag_policies: at least one assigner (e.g. the deployer-<env> service principals)."
  }
  validation {
    condition     = alltrue(flatten([for t in values(var.tag_policies) : [for p in concat(t.assigners, t.managers) : can(regex("^(servicePrincipals|groups|users)/.+", p))]]))
    error_message = "tag_policies principals: servicePrincipals/<application_id>, groups/<name> or users/<name>."
  }
}
