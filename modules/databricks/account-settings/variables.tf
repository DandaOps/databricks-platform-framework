variable "disable_legacy_features" {
  type    = bool
  default = false
}
variable "personal_compute" {
  type    = string
  default = null
  validation {
    condition     = var.personal_compute == null || contains(["ON", "DELEGATE"], coalesce(var.personal_compute, "x"))
    error_message = "personal_compute must be ON or DELEGATE (or null)."
  }
}
variable "network_policies" {
  type = map(object({
    restriction_mode = string                       # FULL_ACCESS | RESTRICTED_ACCESS
    enforcement_mode = optional(string, "ENFORCED") # ENFORCED | DRY_RUN
    allowed_domains  = optional(list(string), [])
    allowed_storage = optional(list(object({
      type                  = string # AZURE_STORAGE | AWS_S3
      azure_storage_account = optional(string)
      azure_storage_service = optional(string) # dfs | blob
      bucket_name           = optional(string)
      region                = optional(string)
    })), [])
  }))
  default = {}
  validation {
    condition = alltrue([for p in values(var.network_policies) :
      contains(["FULL_ACCESS", "RESTRICTED_ACCESS"], p.restriction_mode) && contains(["ENFORCED", "DRY_RUN"], p.enforcement_mode)
    ])
    error_message = "restriction_mode: FULL_ACCESS | RESTRICTED_ACCESS; enforcement_mode: ENFORCED | DRY_RUN."
  }
  validation {
    condition     = !contains(keys(var.network_policies), "default-policy")
    error_message = "default-policy is reserved; use another name."
  }
}
