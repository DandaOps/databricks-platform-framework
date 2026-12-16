# Cross-file YAML rules, checked at plan time.
resource "terraform_data" "config_checks" {
  lifecycle {
    precondition {
      condition     = local.private_link.public_network_access || local.private_link.back_end
      error_message = "databricks.yaml: private_link.public_network_access = false requires private_link.back_end = true."
    }
    precondition {
      condition     = !local.private_link.browser_authentication || local.private_link.front_end
      error_message = "databricks.yaml: private_link.browser_authentication requires private_link.front_end = true."
    }
    precondition {
      condition     = !try(local.compliance_raw.compliance_security_profile, false) || (try(local.compliance_raw.enhanced_security_monitoring, false) && try(local.compliance_raw.automatic_cluster_update, false))
      error_message = "databricks.yaml: compliance.compliance_security_profile requires enhanced_security_monitoring and automatic_cluster_update."
    }
    precondition {
      condition     = contains(["nat", "firewall", "none"], local.egress_type)
      error_message = "networking.yaml: egress.type must be nat, firewall or none."
    }
    precondition {
      condition     = contains(["nsp", "none"], local.serverless_access)
      error_message = "networking.yaml: serverless_access must be nsp or none."
    }
    precondition {
      condition     = !local.cmk_services || local.azure_databricks_sp_object_id != null
      error_message = "key-vault.yaml: cmk.managed_services requires azure_databricks_sp_object_id."
    }
    precondition {
      condition     = !local.cmk_enabled || try(local.cmk.key_vault_name, null) != null
      error_message = "key-vault.yaml: cmk.enabled requires cmk.key_vault_name."
    }
    precondition {
      condition     = !try(local.data_factory.managed_private_endpoints, false) || try(local.data_factory.managed_vnet, false)
      error_message = "data-factory.yaml: managed_private_endpoints requires managed_vnet: true."
    }
    precondition {
      condition     = try(local.budget.amount, null) == null || (try(local.budget.start_date, null) != null && length(try(local.budget.emails, [])) > 0)
      error_message = "general.yaml: budget.amount requires budget.start_date and budget.emails."
    }
  }
}
