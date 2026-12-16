variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type        = string
  description = "Must be the workspace and storage region."
}
variable "service_tags" {
  type        = list(string)
  description = "Regional tag recommended, e.g. AzureDatabricksServerless.WestEurope."
}
variable "resources" {
  type        = map(string)
  description = "Static key → resource ID to associate (storage accounts)."
}
variable "access_mode" {
  type        = string
  default     = "Learning"
  description = "Learning (transition mode, recommended by Databricks) | Enforced | Audit."
  validation {
    condition     = contains(["Learning", "Enforced", "Audit"], var.access_mode)
    error_message = "access_mode must be Learning, Enforced or Audit."
  }
}
variable "tags" {
  type    = map(string)
  default = {}
}
