# The catalog Databricks creates with a new workspace (named after it) is open to all workspace users.
# databricks_grants is AUTHORITATIVE: only the listed principals keep privileges. Used only here,
# because this catalog belongs to a single workspace (product catalogs use databricks_grant).
resource "databricks_grants" "this" {
  catalog = var.name

  dynamic "grant" {
    for_each = var.grants
    content {
      principal  = grant.key
      privileges = grant.value
    }
  }
}
