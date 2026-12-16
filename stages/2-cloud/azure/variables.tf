variable "config_dir" {
  type        = string
  description = "Path to the deployments repository checkout (YAML configuration)."
}

variable "environment" {
  type        = string
  description = "Environment folder under environments/ (dev, test, prod, ...)."
}

# Explicit instead of the caller identity: stage 2 is planned by the read-only reader-<env>
# and the deployer applies that plan, so "current" would grant the reader these rights.
variable "deployer_principal_id" {
  type        = string
  description = "Object ID of deployer-<env> (Key Vault access policy, CMK Crypto Officer). CI: vars.DEPLOYER_PRINCIPAL_ID."

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.deployer_principal_id))
    error_message = "deployer_principal_id must be a GUID (object ID of deployer-<env>)."
  }
}
