resource "databricks_instance_pool" "this" {
  for_each                              = var.instance_pools
  instance_pool_name                    = each.key
  node_type_id                          = each.value.node_type
  min_idle_instances                    = each.value.min_idle
  max_capacity                          = each.value.max_capacity
  idle_instance_autotermination_minutes = each.value.idle_minutes
  preloaded_spark_versions              = each.value.preloaded_spark_versions
  custom_tags                           = merge(each.value.tags, { env = var.environment })

  dynamic "node_type_flexibility" {
    for_each = length(each.value.alternate_node_types) > 0 ? [1] : []
    content {
      alternate_node_type_ids = each.value.alternate_node_types
    }
  }
  dynamic "aws_attributes" {
    for_each = contains(["ON_DEMAND", "SPOT"], coalesce(each.value.availability, "x")) ? [1] : []
    content {
      availability = each.value.availability
    }
  }
  dynamic "azure_attributes" {
    for_each = contains(["ON_DEMAND_AZURE", "SPOT_AZURE"], coalesce(each.value.availability, "x")) ? [1] : []
    content {
      availability = each.value.availability
    }
  }
}

# CAN_ATTACH_TO for the bundles service principals of the listed products and for user groups.
resource "databricks_permissions" "instance_pools" {
  for_each         = { for k, p in var.instance_pools : k => p if length(p.products) + length(p.user_groups) > 0 }
  instance_pool_id = databricks_instance_pool.this[each.key].id

  dynamic "access_control" {
    for_each = each.value.products
    content {
      service_principal_name = access_control.value
      permission_level       = "CAN_ATTACH_TO"
    }
  }

  dynamic "access_control" {
    for_each = toset(each.value.user_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_ATTACH_TO"
    }
  }
}
