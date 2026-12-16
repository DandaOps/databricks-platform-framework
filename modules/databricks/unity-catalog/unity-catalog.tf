locals {
  prefix = "${var.customer}-${var.environment}"
}

resource "databricks_storage_credential" "lake" {
  name           = "sc-${local.prefix}-lake"
  isolation_mode = "ISOLATION_MODE_ISOLATED"

  dynamic "azure_managed_identity" {
    for_each = var.azure_access_connector_id == null ? [] : [1]
    content {
      access_connector_id = var.azure_access_connector_id
      managed_identity_id = var.azure_managed_identity_id
    }
  }

  dynamic "aws_iam_role" {
    for_each = var.aws_iam_role_arn == null ? [] : [1]
    content {
      role_arn = var.aws_iam_role_arn
    }
  }
}

resource "databricks_external_location" "lake" {
  name = "el-${local.prefix}-lake"
  url  = var.lake_url
  # AWS: the IAM role module returns the credential name only after its policy exists.
  credential_name = coalesce(var.credential_name_when_ready, databricks_storage_credential.lake.name)
  isolation_mode  = "ISOLATION_MODE_ISOLATED"

  # Managed file events (faster file-arrival triggers). Azure: queue in the lake's resource group
  # (access connector needs queue + Event Grid roles); AWS: SQS/SNS via the UC role policy.
  enable_file_events = var.file_events ? true : null
  dynamic "file_event_queue" {
    for_each = var.file_events ? [1] : []
    content {
      dynamic "managed_aqs" {
        for_each = var.azure_access_connector_id == null ? [] : [1]
        content {
          resource_group  = var.azure_file_events.resource_group
          subscription_id = var.azure_file_events.subscription_id
        }
      }
      dynamic "managed_sqs" {
        for_each = var.aws_iam_role_arn == null ? [] : [1]
        content {}
      }
    }
  }
}

# One catalog per product and environment: <env>_<product>. ISOLATED → bound to this workspace only.
resource "databricks_catalog" "product" {
  for_each                       = var.products
  name                           = "${var.environment}_${each.key}"
  storage_root                   = "${var.lake_url}${each.key}"
  isolation_mode                 = "ISOLATED"
  comment                        = "Data product ${each.key} (${var.environment})"
  owner                          = each.value.owner
  enable_predictive_optimization = each.value.predictive_optimization
  depends_on                     = [databricks_external_location.lake]
}

# Landing zone: ADF writes here, DAB jobs trigger on file arrival at /Volumes/<env>_<product>/landing/files/
resource "databricks_schema" "landing" {
  for_each     = var.products
  catalog_name = databricks_catalog.product[each.key].name
  name         = "landing"
}

resource "databricks_volume" "landing" {
  for_each         = var.products
  catalog_name     = databricks_catalog.product[each.key].name
  schema_name      = databricks_schema.landing[each.key].name
  name             = "files"
  volume_type      = "EXTERNAL"
  storage_location = "${var.lake_url}landing/${each.key}/"
  depends_on       = [databricks_external_location.lake]
}

resource "databricks_grant" "bundles_catalog" {
  for_each   = var.products
  catalog    = databricks_catalog.product[each.key].name
  principal  = each.value.bundles_application_id
  privileges = var.bundles_catalog_privileges
}

resource "databricks_grant" "readers_catalog" {
  for_each   = { for p in flatten([for k, v in var.products : [for g in v.reader_groups : { product = k, group = g }]]) : "${p.product}/${p.group}" => p }
  catalog    = databricks_catalog.product[each.value.product].name
  principal  = each.value.group
  privileges = var.reader_privileges
}

# Discovery without data access (e.g. "account users"): metadata only, in the bound workspaces.
resource "databricks_grant" "browse_catalog" {
  for_each   = { for p in setproduct(keys(var.products), var.browse_principals) : "${p[0]}/${p[1]}" => { product = p[0], principal = p[1] } }
  catalog    = databricks_catalog.product[each.value.product].name
  principal  = each.value.principal
  privileges = ["BROWSE"]
}
