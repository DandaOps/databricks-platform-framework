variable "workspace_conf" {
  type        = map(string)
  description = "Workspace settings (string values), e.g. enableTokensConfig, maxTokenLifetimeDays."
  default     = {}
}
variable "ip_access_lists" {
  type = map(object({
    type  = optional(string, "ALLOW")
    cidrs = list(string)
  }))
  default = {}
}
variable "secret_scopes" {
  type = map(object({
    key_vault_id  = optional(string)
    key_vault_uri = optional(string)
    acls          = optional(map(string), {})
    products      = optional(map(string), {}) # product → bundles application ID (READ)
  }))
  default = {}
}
variable "token_users" {
  type        = list(string)
  description = "Groups allowed to create personal access tokens (needs enableTokensConfig = true). Empty = no ACL."
  default     = []
}
variable "password_users" {
  type        = list(string)
  description = "AWS: groups allowed to sign in / call APIs with passwords (null = unchanged)."
  default     = null
}
