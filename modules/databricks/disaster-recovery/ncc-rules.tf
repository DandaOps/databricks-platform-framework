# Private connectivity (Azure): each workspace's NCC needs blob + dfs endpoints to BOTH lakes, because
# replication pulls from the primary and reverses after a failover. The secondary NCC's endpoints to the
# primary lake are passed to its own serverless-network module; these are the primary NCC's endpoints to
# the secondary lake. Approve them on the secondary lake (Networking → Private endpoint connections).
resource "databricks_mws_ncc_private_endpoint_rule" "primary" {
  for_each                       = var.primary_ncc_rules
  network_connectivity_config_id = var.primary_ncc_id
  resource_id                    = each.value.resource_id
  group_id                       = each.value.group_id
}
