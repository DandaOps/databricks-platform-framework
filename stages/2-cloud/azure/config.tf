locals {
  env_dir      = "${var.config_dir}/environments/${var.environment}"
  account      = yamldecode(file("${var.config_dir}/account/account.yaml"))
  general      = yamldecode(file("${local.env_dir}/general.yaml"))
  networking   = yamldecode(file("${local.env_dir}/networking.yaml"))
  storage      = yamldecode(file("${local.env_dir}/storage.yaml"))
  key_vault    = yamldecode(file("${local.env_dir}/key-vault.yaml"))
  monitoring   = yamldecode(file("${local.env_dir}/monitoring.yaml"))
  databricks   = yamldecode(file("${local.env_dir}/databricks.yaml"))
  data_factory = yamldecode(file("${local.env_dir}/data-factory.yaml"))
  # Optional file (feature off when missing).
  event_hubs = yamldecode(fileexists("${local.env_dir}/event-hubs.yaml") ? file("${local.env_dir}/event-hubs.yaml") : "{}")

  name = "${local.account.customer}-${var.environment}"
  tags = try(local.general.tags, {})

  private_endpoints = try(local.networking.private_endpoints.enabled, false)
  key_vault_enabled = try(local.key_vault.enabled, false)
  log_analytics     = try(local.monitoring.log_analytics.enabled, false)
  adf_enabled       = try(local.data_factory.enabled, false)
  event_hubs_on     = try(local.event_hubs.enabled, false)

  # Egress of the Databricks subnets: nat (default) | firewall | none.
  egress_type = try(local.networking.egress.type, "nat")

  # Private Link. Legacy boolean private_link: true = back-end + front-end, no public access.
  private_link_raw    = try(local.databricks.private_link, false)
  private_link_legacy = try(tobool(local.private_link_raw), null)
  private_link = local.private_link_legacy != null ? {
    back_end               = local.private_link_legacy
    front_end              = local.private_link_legacy
    browser_authentication = false
    public_network_access  = !local.private_link_legacy
    } : {
    back_end               = try(local.private_link_raw.back_end, false)
    front_end              = try(local.private_link_raw.front_end, false)
    browser_authentication = try(local.private_link_raw.browser_authentication, false)
    public_network_access  = try(local.private_link_raw.public_network_access, true)
  }
  # One databricks_ui_api endpoint in the workspace VNet serves back-end and front-end here.
  ui_api_endpoint = local.private_link.back_end || local.private_link.front_end

  # Workspace (DBFS root) storage.
  workspace_storage          = try(local.databricks.workspace_storage, {})
  workspace_storage_firewall = try(local.workspace_storage.firewall, false)

  # Serverless → firewalled lake: network security perimeter (default when the lake firewall is on).
  serverless_access = try(local.networking.serverless_access, local.private_endpoints ? "nsp" : "none")

  # Customer-managed keys (separate RBAC key vault).
  cmk           = try(local.key_vault.cmk, {})
  cmk_enabled   = try(local.cmk.enabled, false)
  cmk_services  = local.cmk_enabled && try(local.cmk.managed_services, false)
  cmk_disks     = local.cmk_enabled && try(local.cmk.managed_disks, false)
  cmk_dbfs_root = local.cmk_enabled && try(local.cmk.dbfs_root, false)

  file_events = try(local.storage.file_events, true)

  dns_zones = distinct(concat(
    local.private_endpoints || local.workspace_storage_firewall ? ["privatelink.dfs.core.windows.net", "privatelink.blob.core.windows.net"] : [],
    local.private_endpoints && (local.key_vault_enabled || local.cmk_enabled) ? ["privatelink.vaultcore.azure.net"] : [],
    local.ui_api_endpoint || local.private_link.browser_authentication ? ["privatelink.azuredatabricks.net"] : [],
    local.private_endpoints && local.event_hubs_on ? ["privatelink.servicebus.windows.net"] : [],
  ))
}
