# Account setting for NEW workspaces: no DBFS root/mounts, no Hive metastore, no No-isolation
# clusters, no runtimes before 13.3 LTS. Existing workspaces are not changed.
resource "databricks_disable_legacy_features_setting" "this" {
  count = var.disable_legacy_features ? 1 : 0
  disable_legacy_features {
    value = true
  }
}
