# AWS only (Azure: azurerm_databricks_workspace). Needs the Enhanced Security and Compliance add-on.
# The compliance security profile CANNOT be disabled once enabled; it restarts compute.
resource "databricks_compliance_security_profile_workspace_setting" "this" {
  count = var.compliance_security_profile == null ? 0 : 1
  compliance_security_profile_workspace {
    is_enabled           = true
    compliance_standards = var.compliance_security_profile.standards
  }
}

resource "databricks_enhanced_security_monitoring_workspace_setting" "this" {
  count = var.enhanced_security_monitoring ? 1 : 0
  enhanced_security_monitoring_workspace {
    is_enabled = true
  }
  depends_on = [databricks_compliance_security_profile_workspace_setting.this]
}

resource "databricks_automatic_cluster_update_workspace_setting" "this" {
  count = var.automatic_cluster_update == null ? 0 : 1
  automatic_cluster_update_workspace {
    enabled                              = true
    restart_even_if_no_updates_available = var.automatic_cluster_update.restart_even_if_no_updates
    maintenance_window {
      week_day_based_schedule {
        day_of_week = var.automatic_cluster_update.day_of_week
        frequency   = var.automatic_cluster_update.frequency
        window_start_time {
          hours   = var.automatic_cluster_update.hour
          minutes = 0
        }
      }
    }
  }
  depends_on = [databricks_compliance_security_profile_workspace_setting.this]
}
