variable "name" {
  type = string
}
variable "target_resource_id" {
  type        = string
  description = "e.g. a storage account blob service: <account id>/blobServices/default."
}
variable "log_analytics_workspace_id" {
  type = string
}
variable "category_groups" {
  type        = list(string)
  default     = ["allLogs"]
  description = "allLogs | audit."
}
variable "categories" {
  type    = list(string)
  default = []
}
variable "metrics" {
  type        = list(string)
  default     = []
  description = "Metric categories, e.g. AllMetrics."
}
