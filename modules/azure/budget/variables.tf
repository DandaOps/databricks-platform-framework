variable "name" {
  type = string
}
variable "subscription_id" {
  type        = string
  description = "Subscription GUID."
}
variable "amount" {
  type        = number
  description = "Monthly amount in the billing currency."
}
variable "start_date" {
  type        = string
  description = "First day of a month, RFC 3339, e.g. 2027-01-01T00:00:00Z."
}
variable "thresholds" {
  type        = list(number)
  default     = [80, 100]
  description = "Percent of the amount (forecasted cost) that triggers an e-mail."
}
variable "contact_emails" {
  type = list(string)
}
