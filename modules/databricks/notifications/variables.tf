variable "destinations" {
  type = map(object({
    type   = optional(string, "email") # email | slack | microsoft_teams | generic_webhook | pagerduty
    emails = optional(list(string), [])
  }))
  default = {}
  validation {
    condition     = alltrue([for d in values(var.destinations) : contains(["email", "slack", "microsoft_teams", "generic_webhook", "pagerduty"], d.type)])
    error_message = "notification destination type: email, slack, microsoft_teams, generic_webhook or pagerduty."
  }
  validation {
    condition     = alltrue([for d in values(var.destinations) : (d.type == "email") == (length(d.emails) > 0)])
    error_message = "emails are required for type email and only allowed there."
  }
}

variable "secrets" {
  type        = map(map(string))
  description = "Destination name → {url | integration_key | username | password}. Write-only, never in state."
  default     = {}
  sensitive   = true
  ephemeral   = true
}

variable "secrets_version" {
  type        = number
  description = "Bump to send rotated secrets (config_wo_version)."
  default     = 1
}
