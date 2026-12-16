locals {
  account    = yamldecode(file("${var.config_dir}/account/account.yaml"))
  identity   = yamldecode(file("${var.config_dir}/account/identity.yaml"))
  metastores = yamldecode(file("${var.config_dir}/account/metastores.yaml")).metastores
  # Optional files (an empty map when absent).
  budgets          = try(yamldecode(file("${var.config_dir}/account/budgets.yaml")).budgets, {})
  network_policies = try(yamldecode(file("${var.config_dir}/account/network-policies.yaml")).network_policies, {})

  environments = [for d in local.identity.deployers : d if d != "account"]
  bundles      = [for p in setproduct(local.identity.products, local.environments) : "${p[0]}-${p[1]}"]
  bundles_meta = { for p in setproduct(local.identity.products, local.environments) : "${p[0]}-${p[1]}" => { product = p[0], environment = p[1] } }
}
