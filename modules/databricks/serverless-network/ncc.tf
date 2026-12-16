# Serverless network connectivity: one NCC per environment (same region as the workspace).
resource "databricks_mws_network_connectivity_config" "this" {
  count  = var.ncc ? 1 : 0
  name   = var.name
  region = var.region
}

resource "databricks_mws_ncc_binding" "this" {
  count                          = var.ncc ? 1 : 0
  network_connectivity_config_id = databricks_mws_network_connectivity_config.this[0].network_connectivity_config_id
  workspace_id                   = var.workspace_id
}

# Private endpoints from serverless compute. Azure: approve each endpoint on the target resource
# (portal or `az network private-endpoint-connection approve`) — rules stay PENDING until then.
# AWS (Public Preview): S3 buckets via the regional S3 endpoint service.
resource "databricks_mws_ncc_private_endpoint_rule" "this" {
  for_each                       = var.ncc ? var.private_endpoint_rules : {}
  network_connectivity_config_id = databricks_mws_network_connectivity_config.this[0].network_connectivity_config_id
  resource_id                    = each.value.resource_id
  group_id                       = each.value.group_id
  endpoint_service               = each.value.endpoint_service
  resource_names                 = each.value.resource_names
}
