# Lakehouse Federation. Non-secret options come from YAML; secrets either as Unity Catalog secret
# references ("{{secrets/<catalog>.<schema>.<name>}}") in options, or write-only via var.secret_options
# (never stored in plan/state; bump secret_options_version to resend).
# Schema-level (product set): <env>_<product>.<schema>.<name>, e.g. an HTTP connection to an MCP server
# (options is_mcp_connection = "true") used by the product's AI Gateway MCP service (DAB). Needs
# CREATE_CONNECTION on that schema: deployer-<env> owns the catalog and the landing schema.
resource "databricks_connection" "this" {
  for_each           = var.connections
  name               = each.value.product == null ? "${var.environment}_${each.key}" : each.key
  parent             = each.value.product == null ? null : "schemas/${var.environment}_${each.value.product}.${each.value.schema}"
  connection_type    = each.value.type
  options            = each.value.options
  options_wo         = each.value.secret_options_version == null ? null : jsonencode(var.secret_options[each.key])
  options_wo_version = each.value.secret_options_version
  comment            = each.value.comment
}

locals {
  # Full names: <env>_<name> (metastore-level) or <env>_<product>.<schema>.<name> (schema-level).
  connection_names = { for k, c in databricks_connection.this : k => c.parent == null ? c.name : "${trimprefix(c.parent, "schemas/")}.${c.name}" }
  connection_users = { for g in flatten([for c, v in var.connections : concat(
    [for grp in v.users : { connection = c, id = grp, principal = grp }],
    v.product == null ? [] : [{ connection = c, id = "bundles", principal = v.bundles_application_id }],
  )]) : "${g.connection}/${g.id}" => g }
}

# USE_CONNECTION for the listed groups and, for schema-level connections, bundles-<product>-<env>.
resource "databricks_grant" "use_connection" {
  for_each           = local.connection_users
  foreign_connection = local.connection_names[each.value.connection]
  principal          = each.value.principal
  privileges         = ["USE_CONNECTION"]
}
