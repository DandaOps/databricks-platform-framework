variable "name" {
  type = string
}
variable "resource_group_name" {
  type = string
}
variable "location" {
  type = string
}
variable "sku" {
  type    = string
  default = "premium"
  validation {
    condition     = var.sku == "premium"
    error_message = "Unity Catalog and the platform security features require the premium SKU."
  }
}
variable "managed_resource_group_name" {
  type = string
}
variable "virtual_network_id" {
  type = string
}
variable "public_subnet_name" {
  type = string
}
variable "private_subnet_name" {
  type = string
}
variable "public_subnet_nsg_association_id" {
  type = string
}
variable "private_subnet_nsg_association_id" {
  type = string
}
variable "private_link_enabled" {
  type        = bool
  default     = false
  description = "Shortcut: back-end private link and no public access (see the two explicit variables)."
}
variable "diagnostics_enabled" {
  type    = bool
  default = false
}
variable "log_analytics_workspace_id" {
  type    = string
  default = null
}
variable "diagnostic_category_groups" {
  type        = list(string)
  default     = ["allLogs"]
  description = "Log category groups (allLogs | audit)."
}
variable "diagnostic_categories" {
  type        = list(string)
  default     = []
  description = "Individual log categories in addition to the groups, e.g. [accounts, clusters, jobs]."
}
variable "public_network_access_enabled" {
  type        = bool
  default     = null
  description = "Front-end public access; null = !private_link_enabled. false requires back-end private link."
  validation {
    condition     = var.public_network_access_enabled != false || coalesce(var.back_end_private_link_enabled, var.private_link_enabled)
    error_message = "public_network_access_enabled = false requires back-end private link (NoAzureDatabricksRules)."
  }
}
variable "back_end_private_link_enabled" {
  type        = bool
  default     = null
  description = "NoAzureDatabricksRules (classic compute → control plane over the databricks_ui_api endpoint); null = private_link_enabled."
}
variable "default_storage_firewall_enabled" {
  type        = bool
  default     = false
  description = "Workspace storage (DBFS root) firewall; needs access_connector_id and dfs/blob private endpoints."
}
variable "access_connector_id" {
  type    = string
  default = null
}
variable "storage_account_name" {
  type        = string
  default     = null
  description = "Static workspace storage account name (set before creation)."
}
variable "storage_account_sku_name" {
  type        = string
  default     = null
  description = "Workspace storage SKU, e.g. Standard_ZRS; null = Azure default (Standard_GRS)."
}
variable "infrastructure_encryption_enabled" {
  type    = bool
  default = false
}
variable "cmk_key_vault_id" {
  type        = string
  default     = null
  description = "RBAC key vault holding the CMK keys (role assignments for the workspace identities)."
}
variable "managed_services_cmk_key_id" {
  type    = string
  default = null
}
variable "managed_disk_cmk_enabled" {
  type    = bool
  default = false
}
variable "managed_disk_cmk_key_id" {
  type    = string
  default = null
  validation {
    condition     = !var.managed_disk_cmk_enabled || var.managed_disk_cmk_key_id != null
    error_message = "managed_disk_cmk_enabled requires managed_disk_cmk_key_id."
  }
}
variable "managed_disk_cmk_rotation_to_latest_version_enabled" {
  type    = bool
  default = true
}
variable "dbfs_root_cmk_enabled" {
  type    = bool
  default = false
}
variable "dbfs_root_cmk_key_id" {
  type    = string
  default = null
  validation {
    condition     = !var.dbfs_root_cmk_enabled || var.dbfs_root_cmk_key_id != null
    error_message = "dbfs_root_cmk_enabled requires dbfs_root_cmk_key_id."
  }
}
variable "enhanced_security_compliance" {
  type = object({
    compliance_security_profile_enabled   = optional(bool, false)
    compliance_security_profile_standards = optional(list(string), [])
    enhanced_security_monitoring_enabled  = optional(bool, false)
    automatic_cluster_update_enabled      = optional(bool, false)
  })
  default     = null
  description = "null = block not set."
}
variable "tags" {
  type    = map(string)
  default = {}
}
