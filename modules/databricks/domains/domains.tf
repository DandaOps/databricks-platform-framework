# Public Preview. Discover domains (account-wide, built on governed tags): applied once, by the metastore
# governance environment. The governed tag (account/metastores.yaml tag_policies) must exist first.
# Workspace admins (deployer-<env>) have MANAGE DISCOVER by default. Assets join a domain by its tag.
locals {
  top = { for k, d in var.domains : k => d if !strcontains(k, "/") }
  sub = { for k, d in var.domains : k => d if strcontains(k, "/") }
}

resource "databricks_domain" "top" {
  for_each            = local.top
  tag_key             = each.key
  subtitle            = each.value.subtitle
  description         = each.value.description
  draft               = each.value.draft
  icon                = each.value.icon
  business_owner_ids  = length(each.value.business_owner_ids) > 0 ? each.value.business_owner_ids : null
  technical_owner_ids = length(each.value.technical_owner_ids) > 0 ? each.value.technical_owner_ids : null
}

resource "databricks_domain" "sub" {
  for_each            = local.sub
  tag_key             = each.key
  parent_domain_id    = databricks_domain.top[split("/", each.key)[0]].domain_id
  subtitle            = each.value.subtitle
  description         = each.value.description
  draft               = each.value.draft
  icon                = each.value.icon
  business_owner_ids  = length(each.value.business_owner_ids) > 0 ? each.value.business_owner_ids : null
  technical_owner_ids = length(each.value.technical_owner_ids) > 0 ? each.value.technical_owner_ids : null
}
