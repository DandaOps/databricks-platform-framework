# Libraries / init scripts allowed on standard (shared) access mode compute. One resource per type
# holds the complete list (provider requirement). Metastore-wide.
resource "databricks_artifact_allowlist" "this" {
  for_each      = var.artifact_allowlist
  artifact_type = each.key

  dynamic "artifact_matcher" {
    for_each = toset(each.value)
    content {
      artifact   = artifact_matcher.value
      match_type = "PREFIX_MATCH"
    }
  }
}
