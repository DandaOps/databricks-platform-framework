variable "system_schema_grants" {
  type        = map(list(string))
  description = "Group → system schemas (billing, access, compute, lakeflow, query, ...): USE_CATALOG + USE_SCHEMA + SELECT."
  default     = {}
}
variable "enable_system_schemas" {
  type    = list(string)
  default = []
}
variable "artifact_allowlist" {
  type        = map(list(string))
  description = "INIT_SCRIPT | LIBRARY_JAR | LIBRARY_MAVEN → path prefixes or Maven coordinates."
  default     = {}
  validation {
    condition     = alltrue([for t in keys(var.artifact_allowlist) : contains(["INIT_SCRIPT", "LIBRARY_JAR", "LIBRARY_MAVEN"], t)])
    error_message = "artifact_allowlist keys: INIT_SCRIPT, LIBRARY_JAR, LIBRARY_MAVEN."
  }
}
variable "tag_policies" {
  type = map(object({
    description = optional(string)
    values      = optional(list(string), [])
  }))
  default = {}
}
