# Workspace base environments for serverless notebooks and jobs (workspace admin; max 10 per workspace).
# Every workspace user can select them. The YAML spec (environment_version + pip dependencies) is a
# workspace file or UC volume file that users must be able to read; keep it where only admins write.
variable "base_environments" {
  type = map(object({
    display_name = string
    filepath     = string
    type         = optional(string, "CPU") # CPU | GPU
  }))
  description = "Base environment ID (4-63 chars: a-z, 0-9, -) → spec."
  default     = {}
  nullable    = false
  validation {
    condition = length(var.base_environments) <= 10 && alltrue([for k, e in var.base_environments :
      can(regex("^[a-z0-9][a-z0-9-]{2,61}[a-z0-9]$", k)) && contains(["CPU", "GPU"], e.type) &&
      can(regex("^/(Workspace|Volumes)/.+\\.ya?ml$", e.filepath))
    ])
    error_message = "base_environments: at most 10; IDs 4-63 chars [a-z0-9-]; type CPU or GPU; filepath /Workspace/… or /Volumes/… ending in .yaml/.yml."
  }
}

variable "default_base_environment" {
  type = object({
    cpu = optional(string) # key of base_environments (null = Databricks Standard)
    gpu = optional(string)
  })
  description = "Default base environment of new notebooks (null = unchanged)."
  default     = null
  validation {
    condition = var.default_base_environment == null || alltrue([
      for t, k in { CPU = try(var.default_base_environment.cpu, null), GPU = try(var.default_base_environment.gpu, null) } :
      k == null || try(var.base_environments[k].type, "") == t
    ])
    error_message = "default_base_environment cpu/gpu must be keys of base_environments of type CPU/GPU."
  }
}

resource "databricks_environments_workspace_base_environment" "this" {
  for_each                      = var.base_environments
  workspace_base_environment_id = each.key
  display_name                  = each.value.display_name
  filepath                      = each.value.filepath
  base_environment_type         = each.value.type
}

# Singleton: only managed when a default is configured.
resource "databricks_environments_default_workspace_base_environment" "this" {
  count                          = var.default_base_environment == null ? 0 : 1
  cpu_workspace_base_environment = try(databricks_environments_workspace_base_environment.this[var.default_base_environment.cpu].name, null)
  gpu_workspace_base_environment = try(databricks_environments_workspace_base_environment.this[var.default_base_environment.gpu].name, null)
}

output "base_environments" {
  description = "Base environment ID → resource name (workspace-base-environments/<id>)."
  value       = { for k, e in databricks_environments_workspace_base_environment.this : k => e.name }
}
output "default_base_environment" {
  value = try({
    cpu = databricks_environments_default_workspace_base_environment.this[0].cpu_workspace_base_environment
    gpu = databricks_environments_default_workspace_base_environment.this[0].gpu_workspace_base_environment
  }, null)
}
