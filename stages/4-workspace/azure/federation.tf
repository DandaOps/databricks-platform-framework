# Lakehouse Federation: connections + foreign catalogs <env>_<name> (needs feature "connections").
# product: <p> → schema-level connection <env>_<p>.<schema>.<name> (e.g. MCP over HTTP) for bundles-<p>-<env>.
module "federation" {
  source      = "../../../modules/databricks/federation"
  environment = var.environment
  connections = { for k, c in try(local.uc.connections, {}) : k => {
    type                   = c.type
    options                = c.options
    secret_options_version = try(c.secret_options_version, null)
    comment                = try(c.comment, null)
    users                  = try(c.users, [])
    product                = try(c.product, null)
    schema                 = try(c.schema, null)
    bundles_application_id = try(c.product, null) == null ? null : local.ids.bundles["${c.product}-${var.environment}"].application_id
    foreign_catalogs = { for n, f in try(c.foreign_catalogs, {}) : n => {
      options       = f.options
      reader_groups = try(f.reader_groups, [])
      products      = { for p in try(f.products, []) : p => local.ids.bundles["${p}-${var.environment}"].application_id }
    } }
  } }
  secret_options = var.connection_secrets
  depends_on     = [module.workspace_access, module.unity_catalog] # schema-level connections live in product schemas
}
