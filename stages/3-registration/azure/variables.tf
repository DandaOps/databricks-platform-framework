variable "config_dir" {
  type        = string
  description = "Path to the deployments repository checkout (YAML configuration)."
}

variable "environment" {
  type        = string
  description = "Environment folder under environments/ (dev, test, prod, ...)."
}
