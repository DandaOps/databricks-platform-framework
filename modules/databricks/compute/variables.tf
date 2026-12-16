variable "environment" {
  type = string
}
variable "policies" {
  type = map(object({
    node_types             = list(string)
    max_workers            = number
    bundles_application_id = string
    # Allowed runtimes: auto aliases or explicit DBR >= 13.3, incl. ML variants (x-cpu-ml-, x-gpu-ml-).
    spark_version_regex   = optional(string, "^(auto:latest(-lts)?(-ml)?|(13\\.3|1[4-9]\\.[0-9]+|[2-9][0-9]\\.[0-9]+)\\.x-.+)$")
    policy_family_id      = optional(string)
    max_clusters_per_user = optional(number)
    instance_pools        = optional(list(string), [])
    # Libraries on every cluster of the product's policies, one key per entry: pypi, maven, whl, jar, requirements.
    # JAR/Maven on standard access mode clusters also need the metastore artifact allowlist (stage 3).
    libraries = optional(list(map(string)), [])
    # Opt-in interactive-<product> policy for humans.
    interactive = optional(object({
      user_groups                 = list(string)
      max_workers                 = optional(number)
      data_security_mode          = optional(string, "USER_ISOLATION")
      autotermination_minutes     = optional(number, 30)
      autotermination_max_minutes = optional(number)
      max_clusters_per_user       = optional(number)
      policy_family_id            = optional(string)
    }))
  }))
  default = {}
  validation {
    condition = alltrue(flatten([for p in values(var.policies) : [for l in p.libraries :
      length(l) == 1 && alltrue([for k in keys(l) : contains(["pypi", "maven", "whl", "jar", "requirements"], k)])
    ]]))
    error_message = "policies.libraries entries: exactly one of pypi, maven, whl, jar, requirements."
  }
  validation {
    condition     = alltrue([for p in values(var.policies) : p.interactive == null || contains(["USER_ISOLATION", "SINGLE_USER"], try(p.interactive.data_security_mode, ""))])
    error_message = "interactive.data_security_mode must be USER_ISOLATION or SINGLE_USER."
  }
}
variable "instance_pools" {
  type = map(object({
    node_type                = string
    min_idle                 = optional(number, 0)
    max_capacity             = optional(number, 10)
    idle_minutes             = optional(number, 10)
    preloaded_spark_versions = optional(list(string), [])
    tags                     = optional(map(string), {})
    products                 = optional(map(string), {}) # product → bundles application ID
    user_groups              = optional(list(string), [])
    alternate_node_types     = optional(list(string), []) # flexible node types: fallbacks when node_type is unavailable
    availability             = optional(string)           # AWS ON_DEMAND | SPOT, Azure ON_DEMAND_AZURE | SPOT_AZURE
  }))
  default = {}
  validation {
    condition = alltrue([for p in values(var.instance_pools) : length(p.alternate_node_types) <= 5 &&
    (p.availability == null || contains(["ON_DEMAND", "SPOT", "ON_DEMAND_AZURE", "SPOT_AZURE"], coalesce(p.availability, "x")))])
    error_message = "instance pools: at most 5 alternate_node_types; availability ON_DEMAND | SPOT (AWS) or ON_DEMAND_AZURE | SPOT_AZURE (Azure)."
  }
}
variable "warehouses" {
  type = map(object({
    size                 = optional(string, "2X-Small")
    min_clusters         = optional(number, 1)
    max_clusters         = optional(number, 1)
    auto_stop_mins       = optional(number, 10)
    serverless           = optional(bool, true)
    warehouse_type       = optional(string, "PRO")
    enable_photon        = optional(bool, true)
    spot_instance_policy = optional(string)
    statement_timeout    = optional(number) # seconds (null = unchanged, 0 = clear the override)
    channel              = optional(string) # CURRENT | PREVIEW (null = unchanged)
    max_dbu              = optional(number) # REALTIME only: DBU/hour cap (Public Preview)
    tags                 = optional(map(string), {})
    user_groups          = optional(list(string), [])
    products             = optional(map(string), {}) # product → bundles application ID
  }))
  default = {}
  validation {
    condition     = alltrue([for w in values(var.warehouses) : contains(["PRO", "CLASSIC", "REALTIME"], w.warehouse_type) && (!w.serverless || w.warehouse_type != "CLASSIC")])
    error_message = "warehouse_type must be PRO, CLASSIC or REALTIME; serverless warehouses must be PRO or REALTIME."
  }
  validation {
    condition     = alltrue([for w in values(var.warehouses) : w.channel == null || contains(["CURRENT", "PREVIEW"], coalesce(w.channel, "x"))])
    error_message = "warehouse channel must be CURRENT or PREVIEW."
  }
  # Lakehouse Real-Time (Public Preview): serverless, Photon, one cluster, auto-stop 0 or >= 5, max_dbu only here.
  validation {
    condition = alltrue([for w in values(var.warehouses) : w.warehouse_type == "REALTIME" ? (
      w.serverless && w.enable_photon && w.min_clusters == 1 && w.max_clusters == 1 &&
      (w.auto_stop_mins == 0 || w.auto_stop_mins >= 5) && coalesce(w.spot_instance_policy, "COST_OPTIMIZED") == "COST_OPTIMIZED"
    ) : w.max_dbu == null])
    error_message = "REALTIME: serverless, enable_photon, min/max_clusters 1, auto_stop_mins 0 or >= 5, COST_OPTIMIZED; max_dbu only for REALTIME."
  }
}
variable "serverless_interactive_groups" {
  type        = list(string)
  description = "Groups allowed to use the Default Interactive serverless compute (null = unchanged)."
  default     = null
}
variable "serverless_automated_groups" {
  type        = list(string)
  description = "Groups allowed to use the Default Automated serverless compute (null = unchanged)."
  default     = null
}
variable "serverless_bundles" {
  type        = map(string)
  description = "product → bundles application ID, added to the automated serverless ACL."
  default     = {}
}
variable "fixed_spark_conf" {
  type        = map(string)
  description = "Spark conf fixed in every cluster policy (key without the spark_conf. prefix)."
  default     = {}
  nullable    = false
}
