variable "name" {
  type = string
}
variable "aws_account_id" {
  type = string
}
variable "bucket_name" {
  type = string
}
variable "external_id" {
  type = string
}
variable "kms_key_arn" {
  type    = string
  default = null
}
variable "ready_credential_name" {
  type        = string
  description = "Storage credential name; passed back through `credential_name` once the role policy exists."
}
variable "object_tagging" {
  type        = bool
  default     = false
  description = "Grant s3:GetObjectTagging/PutObjectTagging on the bucket (GuardDuty Malware Protection)."
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "permissions_boundary" {
  type        = string
  default     = null
  description = "Permissions boundary ARN of the role (<customer>-deployer-<env>-boundary, created by the bootstrap)."
}
variable "replication_source" {
  type = object({
    bucket_name = string
    kms_key_arn = optional(string)
  })
  default     = null
  description = "Disaster recovery: partner lake bucket (and its KMS key) this role may read."
}
