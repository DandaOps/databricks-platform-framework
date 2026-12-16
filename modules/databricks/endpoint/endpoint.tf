# Registers a General Access private endpoint (Azure private endpoint / AWS interface VPC endpoint created
# in 2-cloud) with the account (use_case SERVICE_DIRECT). Databricks approves it within minutes; context-based
# ingress (network policy) then allows it — by default every registered endpoint — for the workspaces
# reached through the account-level URL, custom URL and stable URLs.
resource "databricks_endpoint" "this" {
  parent       = "accounts/${var.account_id}"
  display_name = var.name
  region       = var.region

  azure_private_endpoint_info = var.azure_private_endpoint == null ? null : {
    private_endpoint_name          = var.azure_private_endpoint.name
    private_endpoint_resource_guid = var.azure_private_endpoint.resource_guid
  }
  aws_vpc_endpoint_info = var.aws_vpc_endpoint_id == null ? null : {
    aws_vpc_endpoint_id = var.aws_vpc_endpoint_id
  }
}
