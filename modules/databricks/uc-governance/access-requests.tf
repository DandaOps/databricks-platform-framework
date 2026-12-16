# Public Preview. Request-for-access destinations of the product catalogs (inherited by their schemas,
# tables and volumes unless these set their own). Without it requests go to the metastore destination,
# because the catalog owner is a service principal / group. Needs ownership or MANAGE on the catalog.
resource "databricks_rfa_access_request_destinations" "catalog" {
  for_each = { for p, c in var.products : p => c.access_requests if c.access_requests != null }
  securable = {
    type      = "CATALOG"
    full_name = var.catalogs[each.key]
  }
  destinations = concat(
    [for e in each.value.emails : { destination_type = "EMAIL", destination_id = e }],
    each.value.url == null ? [] : [{ destination_type = "URL", destination_id = each.value.url }],
  )
}
