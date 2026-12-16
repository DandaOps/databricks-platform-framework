variable "workspace_id" {
  type = number
}
variable "metastore_id" {
  type = string
}
variable "deployer_env_id" {
  type = number
}
variable "deployer_env_application_id" {
  type = string
}
variable "deployer_account_id" {
  type = number
}
variable "deployer_env_privileges" {
  type    = list(string)
  default = ["CREATE_CATALOG", "CREATE_EXTERNAL_LOCATION", "CREATE_STORAGE_CREDENTIAL"]
}
variable "deployer_env_features" {
  type        = list(string)
  description = "connections | service_credentials | sharing | providers | allowlist → extra metastore privileges."
  default     = []
  validation {
    condition     = alltrue([for f in var.deployer_env_features : contains(["connections", "service_credentials", "sharing", "providers", "allowlist"], f)])
    error_message = "deployer_env_features: connections, service_credentials, sharing, providers, allowlist."
  }
}
variable "restrict_workspace_admins" {
  type        = bool
  description = "RESTRICT_TOKENS_AND_JOB_RUN_AS: admins cannot mint tokens or set run_as for arbitrary principals."
  default     = false
}

variable "disable_gov_tag_creation" {
  type        = bool
  description = "With restrict_workspace_admins: workspace admins cannot create governed tags (Public Preview; null = unchanged)."
  default     = null
}
