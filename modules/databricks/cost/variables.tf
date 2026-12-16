variable "account_id" {
  type = string
}
variable "bundles" {
  type = map(object({
    application_id = string
    product        = string
    environment    = string
  }))
  description = "<product>-<env> → bundles service principal (empty = no usage policies)."
  default     = {}
}
variable "budgets" {
  type = map(object({
    amount_usd    = number
    emails        = list(string)
    tags          = optional(map(list(string)), {}) # tag key → accepted values
    workspace_ids = optional(list(number), [])
  }))
  default = {}
}
