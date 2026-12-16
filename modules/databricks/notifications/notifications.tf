# Workspace notification destinations; DAB looks them up by name (identical in every environment).
# Email needs no secret. Slack / Microsoft Teams / generic webhook / PagerDuty take their URL or key from
# var.secrets (write-only, never in state); bump secrets_version to push a rotated value.
resource "databricks_notification_destination" "this" {
  for_each          = var.destinations
  display_name      = each.key
  config_wo_version = each.value.type == "email" ? null : var.secrets_version

  config {
    dynamic "email" {
      for_each = each.value.type == "email" ? [1] : []
      content {
        addresses = each.value.emails
      }
    }
    dynamic "slack" {
      for_each = each.value.type == "slack" ? [1] : []
      content {
        url_wo = var.secrets[each.key]["url"]
      }
    }
    dynamic "microsoft_teams" {
      for_each = each.value.type == "microsoft_teams" ? [1] : []
      content {
        url_wo = var.secrets[each.key]["url"]
      }
    }
    dynamic "generic_webhook" {
      for_each = each.value.type == "generic_webhook" ? [1] : []
      content {
        url_wo      = var.secrets[each.key]["url"]
        username_wo = lookup(var.secrets[each.key], "username", null)
        password_wo = lookup(var.secrets[each.key], "password", null)
      }
    }
    dynamic "pagerduty" {
      for_each = each.value.type == "pagerduty" ? [1] : []
      content {
        integration_key_wo = var.secrets[each.key]["integration_key"]
      }
    }
  }
}

moved {
  from = databricks_notification_destination.email
  to   = databricks_notification_destination.this
}
