variable "federation_policies" {
  type = map(object({
    issuer        = string
    audiences     = optional(list(string)) # null = the Databricks account ID
    subject_claim = optional(string)       # null = sub
    description   = optional(string)
  }))
  default     = {}
  description = "Policy ID → OIDC issuer settings."
  validation {
    condition     = alltrue([for k, p in var.federation_policies : can(regex("^[a-z0-9][a-z0-9-]{0,62}$", k)) && startswith(p.issuer, "https://")])
    error_message = "federation_policies: keys lowercase letters, digits and hyphens; issuer must be an https:// URL."
  }
}

variable "apps" {
  type = map(object({
    redirect_urls                = list(string)
    scopes                       = optional(list(string), ["all-apis", "offline_access"])
    access_token_ttl_in_minutes  = optional(number)
    refresh_token_ttl_in_minutes = optional(number)
  }))
  default     = {}
  description = "App name → public OAuth client settings."
  validation {
    condition = alltrue([for a in values(var.apps) : alltrue([
      for s in a.scopes : contains(["all-apis", "sql", "offline_access", "openid", "profile", "email"], s)
    ])])
    error_message = "apps scopes: all-apis, sql, offline_access, openid, profile, email."
  }
  validation {
    condition = alltrue([for a in values(var.apps) : (
      a.access_token_ttl_in_minutes == null || a.refresh_token_ttl_in_minutes == null ||
      coalesce(a.refresh_token_ttl_in_minutes, 0) >= coalesce(a.access_token_ttl_in_minutes, 0)
    )])
    error_message = "apps: refresh_token_ttl_in_minutes cannot be lower than access_token_ttl_in_minutes."
  }
}
