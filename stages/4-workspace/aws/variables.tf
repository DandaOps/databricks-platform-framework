variable "config_dir" {
  type        = string
  description = "Path to the deployments repository checkout (YAML configuration)."
}

variable "environment" {
  type        = string
  description = "Environment folder under environments/ (dev, test, prod, ...)."
}

variable "connection_secrets" {
  type        = map(map(string))
  description = "Lakehouse Federation: connection name → sensitive options (write-only, never in state). Prefer {{secrets/...}} references in YAML."
  default     = {}
  sensitive   = true
  ephemeral   = true
}

variable "notification_secrets" {
  type        = map(map(string))
  description = "Notification destination name → {url | integration_key | username | password} for Slack, Teams, webhook, PagerDuty (write-only, never in state)."
  default     = {}
  sensitive   = true
  ephemeral   = true
}
