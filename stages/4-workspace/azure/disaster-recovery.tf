# disaster-recovery.yaml (stage-2 file, read-only here): managed disaster recovery needs an account admin
# with ALL PRIVILEGES on every external location the replicated catalogs use. deployer-account creates
# the failover group, so it gets them on this lake in both environments of the pair (replication reverses
# after a failover, so the secondary's lake becomes the source).
locals {
  dr_enabled = try(yamldecode(file("${local.env_dir}/disaster-recovery.yaml")).disaster_recovery.enabled, false)
}

resource "databricks_grant" "dr_deployer_account" {
  count             = local.dr_enabled ? 1 : 0
  external_location = module.unity_catalog.external_location_name
  principal         = local.ids.deployers["account"].application_id
  privileges        = ["ALL_PRIVILEGES"]
}
