# Delta Sharing (Databricks-to-Databricks), governance environment only (needs feature "sharing").
module "sharing" {
  source = "../../../modules/databricks/sharing"
  shares = { for k, s in try(local.sharing.shares, {}) : k => {
    schemas    = try(s.schemas, [])
    tables     = try(s.tables, [])
    recipients = try(s.recipients, [])
    comment    = try(s.comment, null)
  } }
  recipients = { for k, r in try(local.sharing.recipients, {}) : k => {
    sharing_identifier = r.sharing_identifier
    comment            = try(r.comment, null)
  } }
  depends_on = [module.unity_catalog]
}
