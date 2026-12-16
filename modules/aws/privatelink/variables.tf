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
variable "workspace_security_group_id" {
  type = string
}
variable "service_names" {
  type = object({
    rest  = string
    relay = string
  })
  description = "Regional Databricks endpoint services (docs: resources/ip-domain-region), e.g. com.amazonaws.vpce.<region>.vpce-svc-…"
  validation {
    condition     = alltrue([for s in [var.service_names.rest, var.service_names.relay] : startswith(s, "com.amazonaws.vpce.")])
    error_message = "service_names must be Databricks endpoint service names (com.amazonaws.vpce.<region>.vpce-svc-…)."
  }
}
variable "tags" {
  type    = map(string)
  default = {}
}
