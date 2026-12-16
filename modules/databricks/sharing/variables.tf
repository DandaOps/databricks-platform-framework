variable "shares" {
  type = map(object({
    schemas    = optional(list(string), []) # <catalog>.<schema>
    tables     = optional(list(string), []) # <catalog>.<schema>.<table>
    recipients = optional(list(string), []) # keys of var.recipients
    comment    = optional(string)
  }))
  default = {}
}
variable "recipients" {
  type = map(object({
    sharing_identifier = string
    comment            = optional(string)
  }))
  default = {}
}
