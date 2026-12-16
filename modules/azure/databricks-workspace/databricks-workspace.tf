locals {
  # private_link_enabled is the legacy shortcut: back-end private link + no public access.
  public_network_access_enabled = coalesce(var.public_network_access_enabled, !var.private_link_enabled)
  back_end_private_link         = coalesce(var.back_end_private_link_enabled, var.private_link_enabled)
  compliance_set                = var.enhanced_security_compliance != null
}

resource "azurerm_databricks_workspace" "this" {
  name                        = var.name
  resource_group_name         = var.resource_group_name
  location                    = var.location
  sku                         = var.sku
  managed_resource_group_name = var.managed_resource_group_name
  # Back-end private link: Azure manages no NSG rules for control plane traffic (private endpoint).
  # public_network_access_enabled = false requires it (and CI runners inside the network).
  public_network_access_enabled         = local.public_network_access_enabled
  network_security_group_rules_required = local.back_end_private_link ? "NoAzureDatabricksRules" : "AllRules"

  # Workspace (DBFS root) storage account firewall: access via the access connector + private endpoints.
  default_storage_firewall_enabled = var.default_storage_firewall_enabled ? true : null
  access_connector_id              = var.default_storage_firewall_enabled ? var.access_connector_id : null
  # Double encryption of the DBFS root; ForceNew (recreates the workspace).
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled

  # Customer-managed keys. Once enabled they cannot be disabled (managed services) and the
  # key must stay available; versioned key IDs (Databricks does not accept "latest").
  customer_managed_key_enabled                        = var.dbfs_root_cmk_enabled
  managed_services_cmk_key_vault_key_id               = var.managed_services_cmk_key_id
  managed_disk_cmk_key_vault_key_id                   = var.managed_disk_cmk_enabled ? var.managed_disk_cmk_key_id : null
  managed_disk_cmk_rotation_to_latest_version_enabled = var.managed_disk_cmk_enabled ? var.managed_disk_cmk_rotation_to_latest_version_enabled : null
  tags                                                = var.tags

  custom_parameters {
    no_public_ip                                         = true
    virtual_network_id                                   = var.virtual_network_id
    public_subnet_name                                   = var.public_subnet_name
    private_subnet_name                                  = var.private_subnet_name
    public_subnet_network_security_group_association_id  = var.public_subnet_nsg_association_id
    private_subnet_network_security_group_association_id = var.private_subnet_nsg_association_id
    # null = Azure generated name / default SKU. Both are set at creation (changing them recreates the workspace).
    storage_account_name     = var.storage_account_name
    storage_account_sku_name = var.storage_account_sku_name
  }

  # Enhanced security & compliance (compliance security profile, enhanced security monitoring,
  # automatic cluster update). The compliance security profile cannot be disabled once enabled.
  dynamic "enhanced_security_compliance" {
    for_each = local.compliance_set ? [var.enhanced_security_compliance] : []
    content {
      compliance_security_profile_enabled   = enhanced_security_compliance.value.compliance_security_profile_enabled
      compliance_security_profile_standards = enhanced_security_compliance.value.compliance_security_profile_enabled ? enhanced_security_compliance.value.compliance_security_profile_standards : null
      enhanced_security_monitoring_enabled  = enhanced_security_compliance.value.enhanced_security_monitoring_enabled
      automatic_cluster_update_enabled      = enhanced_security_compliance.value.automatic_cluster_update_enabled
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  count                      = var.diagnostics_enabled ? 1 : 0
  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_databricks_workspace.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = toset(var.diagnostic_category_groups)
    content {
      category_group = enabled_log.value
    }
  }
  dynamic "enabled_log" {
    for_each = toset(var.diagnostic_categories)
    content {
      category = enabled_log.value
    }
  }
}
