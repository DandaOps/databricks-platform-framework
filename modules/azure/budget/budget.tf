# Monthly cost budget with e-mail alerts on the environment subscription. Subscription scope,
# because Databricks compute is billed in the managed resource group, not the platform one.
resource "azurerm_consumption_budget_subscription" "this" {
  name            = var.name
  subscription_id = "/subscriptions/${var.subscription_id}"
  amount          = var.amount
  time_grain      = "Monthly"

  time_period {
    start_date = var.start_date
  }

  dynamic "notification" {
    for_each = toset(var.thresholds)
    content {
      enabled        = true
      operator       = "GreaterThanOrEqualTo"
      threshold      = notification.value
      threshold_type = "Forecasted"
      contact_emails = var.contact_emails
    }
  }
}
