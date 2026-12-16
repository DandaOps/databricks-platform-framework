variable "name" {
  type = string
}
variable "key_vault_id" {
  type = string
}
variable "key_size" {
  type    = number
  default = 3072
}
variable "rotate_after" {
  type        = string
  default     = "P1Y"
  description = "ISO 8601 duration after creation for automatic rotation; null = no rotation policy."
}
variable "expire_after" {
  type        = string
  default     = null
  description = "Optional ISO 8601 expiry of each key version (must be longer than rotate_after)."
}
variable "tags" {
  type    = map(string)
  default = {}
}
