# Back-end PrivateLink: register the AWS interface endpoints (2-cloud) with the Databricks account.
resource "databricks_mws_vpc_endpoint" "rest" {
  count               = var.privatelink == null ? 0 : 1
  account_id          = var.databricks_account_id
  vpc_endpoint_name   = "${var.workspace_name}-rest"
  aws_vpc_endpoint_id = var.privatelink.rest_vpc_endpoint_id
  region              = var.region
}

resource "databricks_mws_vpc_endpoint" "relay" {
  count               = var.privatelink == null ? 0 : 1
  account_id          = var.databricks_account_id
  vpc_endpoint_name   = "${var.workspace_name}-relay"
  aws_vpc_endpoint_id = var.privatelink.relay_vpc_endpoint_id
  region              = var.region
}

# Front-end (optional): the REST endpoint in the workspace VPC also serves users/CI inside that network
# (private_access_level ENDPOINT + allow list). A separate transit VPC is out of scope.
resource "databricks_mws_private_access_settings" "this" {
  count                        = var.privatelink == null ? 0 : 1
  private_access_settings_name = "${var.workspace_name}-pas"
  region                       = var.region
  public_access_enabled        = var.privatelink.public_access_enabled
  private_access_level         = var.privatelink.front_end ? "ENDPOINT" : "ACCOUNT"
  allowed_vpc_endpoint_ids     = var.privatelink.front_end ? [databricks_mws_vpc_endpoint.rest[0].vpc_endpoint_id] : null
}
