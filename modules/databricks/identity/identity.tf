resource "databricks_group" "this" {
  for_each     = toset(concat(var.groups, [var.metastore_admins_group]))
  display_name = each.key
}

# Non-CI service principals (e.g. integrations). CI principals are created by bootstrap.
resource "databricks_service_principal" "this" {
  for_each     = toset(var.service_principals)
  display_name = each.key
}

# CI principals created by bootstrap: looked up by name, IDs exported for later stages.
data "databricks_service_principal" "deployer" {
  for_each     = toset(var.deployers)
  display_name = "deployer-${each.key}"
}

data "databricks_service_principal" "bundles" {
  for_each     = toset(var.bundles)
  display_name = "bundles-${each.key}"
}

# deployer-account belongs to metastore-admins → can grant metastore privileges in 3-registration.
resource "databricks_group_member" "deployer_account_metastore_admin" {
  group_id  = databricks_group.this[var.metastore_admins_group].id
  member_id = data.databricks_service_principal.deployer["account"].id
}
