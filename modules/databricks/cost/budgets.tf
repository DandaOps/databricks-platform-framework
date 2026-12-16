# Budgets (Public Preview): monthly e-mail alerts on list-price spend, filtered by tags/workspaces.
resource "databricks_budget" "this" {
  for_each     = var.budgets
  display_name = each.key

  alert_configurations {
    time_period        = "MONTH"
    trigger_type       = "CUMULATIVE_SPENDING_EXCEEDED"
    quantity_type      = "LIST_PRICE_DOLLARS_USD"
    quantity_threshold = tostring(each.value.amount_usd)

    dynamic "action_configurations" {
      for_each = toset(each.value.emails)
      content {
        action_type = "EMAIL_NOTIFICATION"
        target      = action_configurations.value
      }
    }
  }

  filter {
    dynamic "tags" {
      for_each = each.value.tags
      content {
        key = tags.key
        value {
          operator = "IN"
          values   = tags.value
        }
      }
    }

    dynamic "workspace_id" {
      for_each = length(each.value.workspace_ids) > 0 ? [1] : []
      content {
        operator = "IN"
        values   = each.value.workspace_ids
      }
    }
  }
}
