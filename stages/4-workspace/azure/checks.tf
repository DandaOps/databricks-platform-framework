locals {
  # Metastore features (account/metastores.yaml deployer_features) that the YAML of this environment uses.
  required_features = concat(
    # schema-level connections (product set) need CREATE_CONNECTION on the schema only, which deployer-<env> owns
    length([for k, c in try(local.uc.connections, {}) : k if try(c.product, null) == null]) > 0 ? ["connections"] : [],
    length(try(local.uc.service_credentials, {})) > 0 ? ["service_credentials"] : [],
    length(try(local.sharing.shares, {})) + length(try(local.sharing.recipients, {})) > 0 ? ["sharing"] : [],
  )
}

check "metastore_privileges" {
  assert {
    condition     = length(setsubtract(local.required_features, local.deployer_features)) == 0
    error_message = "Add ${jsonencode(setsubtract(local.required_features, local.deployer_features))} to deployer_features of metastore ${try(local.databricks.metastore, "?")} in account/metastores.yaml (stage 3 grants the privileges)."
  }
}

check "sharing_in_governance_env" {
  assert {
    condition     = local.governance_env || length(try(local.uc.sharing.shares, {})) + length(try(local.uc.sharing.recipients, {})) == 0
    error_message = "unity-catalog.yaml sharing is ignored outside the governance environment (${try(local.metastore.governance_env, "unset")})."
  }
}

check "file_events_roles" {
  assert {
    condition     = !try(local.uc.file_events, false) || try(local.cloud.file_events, false)
    error_message = "unity-catalog.yaml file_events needs the access connector file-event roles (storage.yaml file_events in 2-cloud)."
  }
}
