# disaster-recovery.yaml (stage-2 file, read-only here): managed disaster recovery.
# 1. An account admin needs ALL PRIVILEGES on every external location the replicated catalogs use:
#    deployer-account (creates the failover group) on this lake, in both environments of the pair
#    (replication reverses after a failover).
# 2. Server-side copy: in this metastore the external locations of both lake buckets must use the same
#    IAM role. The partner bucket is registered with this lake's storage credential (read only); the role
#    reads it through unity-catalog.tf replication_source and the partner's bucket/key policies (2-cloud).
locals {
  dr         = merge({ enabled = false, partner = null }, try(yamldecode(file("${local.env_dir}/disaster-recovery.yaml")).disaster_recovery, {}))
  dr_storage = local.dr.enabled && try(local.dr.partner.environment, null) != null
}

resource "databricks_grant" "dr_deployer_account" {
  count             = local.dr.enabled ? 1 : 0
  external_location = module.unity_catalog.external_location_name
  principal         = local.ids.deployers["account"].application_id
  privileges        = ["ALL_PRIVILEGES"]
}

resource "databricks_external_location" "dr_partner" {
  count           = local.dr_storage ? 1 : 0
  name            = "el-${local.account.customer}-${var.environment}-dr-${local.dr.partner.environment}"
  url             = "s3://${local.dr.partner.lake_bucket}/"
  credential_name = module.uc_role.credential_name
  read_only       = true
  isolation_mode  = "ISOLATION_MODE_ISOLATED"
  # The partner's bucket policy may not exist yet (its 2-cloud can run after this stage).
  skip_validation = true
  comment         = "Disaster recovery: lake of ${local.dr.partner.environment} (replication source after a failover)"
}

output "disaster_recovery_partner_location" {
  value = local.dr_storage ? databricks_external_location.dr_partner[0].name : null
}
