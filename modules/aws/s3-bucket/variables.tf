variable "name" {
  type = string
}
variable "versioning" {
  type    = bool
  default = true
}
variable "kms_key_arn" {
  type    = string
  default = null
}
variable "attach_policy" {
  type        = bool
  default     = false
  description = "Static flag (count cannot depend on the computed policy JSON)."
}
variable "policy_json" {
  type    = string
  default = null
}
variable "deny_insecure_transport" {
  type        = bool
  default     = false
  description = "Deny every request that does not use TLS (aws:SecureTransport)."
}
variable "abort_incomplete_multipart_upload_days" {
  type        = number
  default     = 7
  description = "Lifecycle: abort incomplete multipart uploads after N days (null disables)."
}
variable "noncurrent_version_expiration_days" {
  type        = number
  default     = null
  description = "Lifecycle: delete noncurrent object versions after N days (null keeps them)."
}
variable "access_logging" {
  type = object({
    target_bucket = string
    target_prefix = optional(string)
  })
  default     = null
  description = "Server access logging target (null disables)."
}
variable "tags" {
  type    = map(string)
  default = {}
}
