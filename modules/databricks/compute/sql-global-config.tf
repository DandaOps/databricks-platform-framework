# Workspace-wide SQL warehouse configuration (workspace admin). Singleton: Terraform owns the whole
# object, so data access properties and instance profiles set elsewhere are cleared. Neither is set here:
# data access goes through Unity Catalog. Any change restarts all running SQL warehouses.
variable "sql_global_config" {
  type = object({
    security_policy   = optional(string)          # DATA_ACCESS_CONTROL | NONE | PASSTHROUGH (null = provider default)
    sql_config_params = optional(map(string), {}) # e.g. ANSI_MODE = "true", TIMEZONE = "UTC"
  })
  description = "null = unchanged (not managed)."
  default     = null
  validation {
    condition     = var.sql_global_config == null || contains(["DATA_ACCESS_CONTROL", "NONE", "PASSTHROUGH"], coalesce(try(var.sql_global_config.security_policy, null), "DATA_ACCESS_CONTROL"))
    error_message = "sql_global_config.security_policy: DATA_ACCESS_CONTROL, NONE or PASSTHROUGH."
  }
}

resource "databricks_sql_global_config" "this" {
  count             = var.sql_global_config == null ? 0 : 1
  security_policy   = var.sql_global_config.security_policy
  sql_config_params = var.sql_global_config.sql_config_params
}

output "sql_global_config" {
  value = try({ security_policy = databricks_sql_global_config.this[0].security_policy, sql_config_params = databricks_sql_global_config.this[0].sql_config_params }, null)
}
