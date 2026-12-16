# Serverless egress network policies; workspaces opt in from stage 3 (databricks.yaml network_policy).
# Storage behind Unity Catalog external locations needs no storage destination entry.
resource "databricks_account_network_policy" "this" {
  for_each          = var.network_policies
  network_policy_id = each.key
  egress = {
    network_access = {
      restriction_mode = each.value.restriction_mode
      allowed_internet_destinations = each.value.restriction_mode == "RESTRICTED_ACCESS" ? [
        for d in each.value.allowed_domains : { destination = d, internet_destination_type = "DNS_NAME" }
      ] : null
      allowed_storage_destinations = each.value.restriction_mode == "RESTRICTED_ACCESS" ? [
        for s in each.value.allowed_storage : {
          storage_destination_type = s.type
          azure_storage_account    = s.azure_storage_account
          azure_storage_service    = s.azure_storage_service
          bucket_name              = s.bucket_name
          region                   = s.region
        }
      ] : null
      policy_enforcement = each.value.restriction_mode == "RESTRICTED_ACCESS" ? { enforcement_mode = each.value.enforcement_mode } : null
    }
  }
}
