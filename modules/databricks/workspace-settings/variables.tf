variable "default_catalog" {
  type    = string
  default = null
}
variable "disable_legacy_access" {
  type    = bool
  default = false
}
variable "disable_legacy_dbfs" {
  type    = bool
  default = false
}
variable "compliance_security_profile" {
  type = object({
    standards = list(string) # e.g. HIPAA, PCI_DSS, NONE
  })
  description = "AWS only. Irreversible once applied (null = off)."
  default     = null
}
variable "enhanced_security_monitoring" {
  type    = bool
  default = false
}
variable "automatic_cluster_update" {
  type = object({
    day_of_week                = optional(string, "SUNDAY")
    frequency                  = optional(string, "FIRST_OF_MONTH")
    hour                       = optional(number, 1)
    restart_even_if_no_updates = optional(bool, false)
  })
  default = null
}
variable "aibi_embedding_policy" {
  type    = string
  default = null
  validation {
    condition     = var.aibi_embedding_policy == null || contains(["ALLOW_ALL_DOMAINS", "ALLOW_APPROVED_DOMAINS", "DENY_ALL_DOMAINS"], coalesce(var.aibi_embedding_policy, "x"))
    error_message = "aibi_embedding_policy: ALLOW_ALL_DOMAINS, ALLOW_APPROVED_DOMAINS or DENY_ALL_DOMAINS."
  }
}
variable "aibi_approved_domains" {
  type    = list(string)
  default = []
}
