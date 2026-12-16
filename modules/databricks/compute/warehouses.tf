resource "databricks_sql_endpoint" "this" {
  for_each                  = var.warehouses
  name                      = each.key
  cluster_size              = each.value.size
  min_num_clusters          = each.value.min_clusters
  max_num_clusters          = each.value.max_clusters
  auto_stop_mins            = each.value.auto_stop_mins
  enable_serverless_compute = each.value.serverless
  warehouse_type            = each.value.warehouse_type
  enable_photon             = each.value.enable_photon
  spot_instance_policy      = each.value.spot_instance_policy
  statement_timeout         = each.value.statement_timeout
  max_dbu                   = each.value.max_dbu

  dynamic "channel" {
    for_each = each.value.channel == null ? [] : [each.value.channel]
    content {
      name = "CHANNEL_NAME_${channel.value}"
    }
  }

  dynamic "tags" {
    for_each = length(each.value.tags) > 0 ? [1] : []
    content {
      dynamic "custom_tags" {
        for_each = each.value.tags
        content {
          key   = custom_tags.key
          value = custom_tags.value
        }
      }
    }
  }
}

# CAN_USE for user groups and for bundles-<product>-<env> of the listed products (DAB looks the warehouse up by name).
resource "databricks_permissions" "warehouses" {
  for_each        = { for k, w in var.warehouses : k => w if length(w.user_groups) + length(w.products) > 0 }
  sql_endpoint_id = databricks_sql_endpoint.this[each.key].id

  dynamic "access_control" {
    for_each = toset(each.value.user_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }

  dynamic "access_control" {
    for_each = each.value.products
    content {
      service_principal_name = access_control.value
      permission_level       = "CAN_USE"
    }
  }
}
