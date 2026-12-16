locals {
  uc_domains         = merge(local.governance_env ? try(local.uc.domains, null) : null)
  uc_received_shares = merge(try(local.uc.received_shares, null))
  # Governed tags (account/metastores.yaml tag_policies) with a fixed list of allowed values.
  uc_tag_values = { for k, t in merge(try(local.metastore.tag_policies, null)) : k => coalesce(try(t.values, null), []) }
  uc_tags = flatten([for p, c in local.catalogs : [
    for k, v in merge(try(local.uc.catalog_tags, null), try(c.tags, null), try(c.landing_tags, null)) :
    { key = k, value = v == null ? "" : tostring(v) }
  ]])
  uc_bad_tags = distinct([for t in local.uc_tags : "${t.key}=${t.value}" if length(try(local.uc_tag_values[t.key], [])) > 0 && !contains(try(local.uc_tag_values[t.key], []), t.value)])
  # Every catalog of this stage is <env>_<name>: products, foreign catalogs and received shares share one namespace.
  uc_foreign_catalogs = flatten([for c in values(merge(try(local.uc.connections, null))) : keys(merge(try(c.foreign_catalogs, null)))])
}

check "governed_tag_values" {
  assert {
    condition     = length(local.uc_bad_tags) == 0
    error_message = "Tag values not allowed by the tag policies in account/metastores.yaml: ${jsonencode(local.uc_bad_tags)}."
  }
}

check "domains_in_governance_env" {
  assert {
    condition     = local.governance_env || length(merge(try(local.uc.domains, null))) == 0
    error_message = "unity-catalog.yaml domains are account-wide and ignored outside the governance environment (${try(local.metastore.governance_env, "unset")})."
  }
}

check "domains_have_governed_tags" {
  assert {
    condition     = length(setsubtract(keys(local.uc_domains), keys(local.uc_tag_values))) == 0
    error_message = "Domains need a governed tag (account/metastores.yaml tag_policies): ${jsonencode(setsubtract(keys(local.uc_domains), keys(local.uc_tag_values)))}."
  }
}

check "received_shares_privileges" {
  assert {
    condition     = length(local.uc_received_shares) == 0 || contains(local.deployer_features, "providers")
    error_message = "unity-catalog.yaml received_shares needs deployer_features: [providers] (USE_PROVIDER) in account/metastores.yaml."
  }
}

check "catalog_names_unique" {
  assert {
    condition     = length(setintersection(keys(local.uc_received_shares), setunion(keys(local.catalogs), local.uc_foreign_catalogs))) == 0
    error_message = "received_shares names collide with product or foreign catalog names (all are <env>_<name>)."
  }
}

check "connection_products" {
  assert {
    condition     = alltrue([for c in values(merge(try(local.uc.connections, null))) : try(c.product, null) == null || contains(keys(local.catalogs), try(c.product, ""))])
    error_message = "unity-catalog.yaml connections.<name>.product must be a product in catalogs (schema-level connection in <env>_<product>)."
  }
}
