# Default catalog for new/restarted compute (null = unchanged). Set it before disabling legacy access.
resource "databricks_default_namespace_setting" "this" {
  count = var.default_catalog == null ? 0 : 1
  namespace {
    value = var.default_catalog
  }
}

# Disables Hive metastore access, DBFS mounts/root and No-isolation clusters for this workspace.
resource "databricks_disable_legacy_access_setting" "this" {
  count = var.disable_legacy_access ? 1 : 0
  disable_legacy_access {
    value = true
  }
  depends_on = [databricks_default_namespace_setting.this]
}

resource "databricks_disable_legacy_dbfs_setting" "this" {
  count = var.disable_legacy_dbfs ? 1 : 0
  disable_legacy_dbfs {
    value = true
  }
}
