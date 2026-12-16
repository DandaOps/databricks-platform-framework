# Unity Catalog service credentials through the lake access connector (target-service RBAC is granted
# to the connector identity in Azure). ACCESS for the bundles SPs of the listed products.
module "service_credentials" {
  source = "../../../modules/databricks/service-credentials"
  prefix = "${local.account.customer}-${var.environment}"
  credentials = { for k, s in try(local.uc.service_credentials, {}) : k => {
    azure_access_connector_id = local.cloud.access_connector_id
    azure_managed_identity_id = try(local.cloud.access_connector_managed_identity_id, null)
    comment                   = try(s.comment, null)
    products                  = { for p in try(s.products, []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
  } }
  depends_on = [module.workspace_access]
}
