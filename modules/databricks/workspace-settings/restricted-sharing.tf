# RBAC workspace asset sharing controls (workspace admin): a principal acting as one of these groups
# (assumed role) cannot share workspace assets the group owns, even with CAN_MANAGE. Users acting as
# themselves and Unity Catalog privileges are unaffected. Max 100 groups; system groups are not allowed.
variable "restricted_sharing_groups" {
  type        = map(string)
  description = "Account group name → numeric group ID (empty = none)."
  default     = {}
  nullable    = false
  validation {
    condition     = length(var.restricted_sharing_groups) <= 100 && length(setintersection(keys(var.restricted_sharing_groups), ["users", "admins", "account users", "account admins"])) == 0
    error_message = "restricted_sharing_groups: at most 100 groups, no system groups (users, admins, account users, account admins)."
  }
}

resource "databricks_assume_group_restricted_sharing_group" "this" {
  for_each                    = var.restricted_sharing_groups
  restricted_sharing_group_id = each.value
}

output "restricted_sharing_groups" {
  value = keys(databricks_assume_group_restricted_sharing_group.this)
}
