variable "name" {
  type = string
}
variable "vpc_id" {
  type = string
}
variable "subnet_ids" {
  type        = list(string)
  description = "Dedicated endpoint subnets."
}
variable "allowed_cidrs" {
  type        = list(string)
  description = "Client networks allowed on 443 (this VPC, peered / transit networks)."
}
variable "service_name" {
  type        = string
  description = "Regional General Access endpoint service (docs: resources/ip-domain-region), com.amazonaws.vpce.<region>.vpce-svc-…"
  validation {
    condition     = startswith(var.service_name, "com.amazonaws.vpce.")
    error_message = "service_name must be a Databricks endpoint service name (com.amazonaws.vpce.<region>.vpce-svc-…)."
  }
}
variable "account_host" {
  type        = string
  default     = null
  description = "Account-level URL host, <name>.databricks.com: custom URL or account-level URL (private hosted zone; null = DNS managed elsewhere)."
  validation {
    condition     = var.account_host == null || can(regex("^[a-z0-9][a-z0-9-]*\\.databricks\\.com$", coalesce(var.account_host, "x")))
    error_message = "account_host must be <name>.databricks.com."
  }
}
variable "tags" {
  type    = map(string)
  default = {}
}
