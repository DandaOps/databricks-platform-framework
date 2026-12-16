output "ncc_id" {
  value = var.ncc ? databricks_mws_network_connectivity_config.this[0].network_connectivity_config_id : null
}
output "private_endpoint_rules" {
  value = { for k, r in databricks_mws_ncc_private_endpoint_rule.this : k => r.rule_id }
}
