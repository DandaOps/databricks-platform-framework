variable "name" {
  type = string
}
variable "vpc_id" {
  type = string
}
variable "destination" {
  type        = string
  default     = "cloud-watch-logs"
  description = "cloud-watch-logs (log group created here) or s3 (existing bucket, its policy managed by its owner)."
  validation {
    condition     = contains(["cloud-watch-logs", "s3"], var.destination)
    error_message = "destination must be cloud-watch-logs or s3."
  }
}
variable "s3_bucket_arn" {
  type    = string
  default = null
  validation {
    condition     = var.destination != "s3" || var.s3_bucket_arn != null
    error_message = "destination s3 needs s3_bucket_arn."
  }
}
variable "retention_days" {
  type    = number
  default = 90
}
variable "traffic_type" {
  type    = string
  default = "ALL"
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
