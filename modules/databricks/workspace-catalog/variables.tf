variable "name" {
  type        = string
  description = "Workspace catalog name."
}
variable "grants" {
  type        = map(list(string))
  description = "Principal → privileges that remain on the workspace catalog (at least one)."
  validation {
    condition     = length(var.grants) > 0
    error_message = "Keep at least one principal (e.g. platform-admins) on the workspace catalog."
  }
}
