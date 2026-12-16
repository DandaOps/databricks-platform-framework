locals {
  # Pools a policy may use: listed explicitly or granted to the product in instance_pools.
  policy_pools = { for p, c in var.policies : p => distinct(concat(c.instance_pools, [for n, pool in var.instance_pools : n if contains(keys(pool.products), p)])) }

  # Shared rules. Pool clusters carry no node_type_id, so node types become optional (no default) when
  # pools are allowed. Workers: autoscale or fixed num_workers (0 = single node, e.g. ML training).
  base_rules = { for p, c in var.policies : p => {
    "node_type_id"          = merge({ type = "allowlist", values = c.node_types }, length(local.policy_pools[p]) > 0 ? { isOptional = true } : {}, length(local.policy_pools[p]) > 0 ? {} : { defaultValue = c.node_types[0] })
    "driver_node_type_id"   = merge({ type = "allowlist", values = c.node_types }, length(local.policy_pools[p]) > 0 ? { isOptional = true } : {}, length(local.policy_pools[p]) > 0 ? {} : { defaultValue = c.node_types[0] })
    "spark_version"         = { type = "regex", pattern = c.spark_version_regex, defaultValue = "auto:latest-lts" }
    "autoscale.min_workers" = { type = "range", minValue = 1, maxValue = c.max_workers, isOptional = true }
    "autoscale.max_workers" = { type = "range", maxValue = c.max_workers, isOptional = true }
    "num_workers"           = { type = "range", minValue = 0, maxValue = c.max_workers, isOptional = true }
    "custom_tags.product"   = { type = "fixed", value = p }
    "custom_tags.env"       = { type = "fixed", value = var.environment }
  } }

  # Fixed Spark configuration in every policy (e.g. AWS regional S3/STS endpoints without internet egress).
  spark_conf_rules = { for k, v in var.fixed_spark_conf : "spark_conf.${k}" => { type = "fixed", value = v } }

  pool_rules = { for p, c in var.policies : p => length(local.policy_pools[p]) == 0 ? {} : {
    "instance_pool_id"        = { type = "allowlist", values = [for n in local.policy_pools[p] : databricks_instance_pool.this[n].id], isOptional = true }
    "driver_instance_pool_id" = { type = "allowlist", values = [for n in local.policy_pools[p] : databricks_instance_pool.this[n].id], isOptional = true }
  } }

  jobs_rules = { for p, c in var.policies : p => merge(local.base_rules[p], local.pool_rules[p], local.spark_conf_rules, {
    "cluster_type"       = { type = "fixed", value = "job" }
    "data_security_mode" = { type = "fixed", value = "SINGLE_USER" }
  }) }

  interactive = { for p, c in var.policies : p => c.interactive if c.interactive != null }
  interactive_rules = { for p, c in local.interactive : p => merge(local.base_rules[p], local.pool_rules[p], local.spark_conf_rules, {
    "cluster_type"       = { type = "fixed", value = "all-purpose" }
    "data_security_mode" = { type = "fixed", value = c.data_security_mode }
    "autoscale.max_workers" = {
      type         = "range", maxValue = coalesce(c.max_workers, var.policies[p].max_workers)
      defaultValue = min(2, coalesce(c.max_workers, var.policies[p].max_workers))
    }
    "autotermination_minutes" = merge(
      { type = c.autotermination_max_minutes == null ? "fixed" : "range" },
      c.autotermination_max_minutes == null ? { value = c.autotermination_minutes } : {},
      c.autotermination_max_minutes == null ? {} : { minValue = 10, maxValue = c.autotermination_max_minutes, defaultValue = c.autotermination_minutes },
    )
  }) }
}

# Jobs only: bundles-<product> (DAB looks it up by name), usable only by the bundles service principal.
# With policy_family_id the rules become overrides of that family (e.g. job-cluster).
resource "databricks_cluster_policy" "bundles" {
  for_each                           = var.policies
  name                               = "bundles-${each.key}"
  definition                         = each.value.policy_family_id == null ? jsonencode(local.jobs_rules[each.key]) : null
  policy_family_id                   = each.value.policy_family_id
  policy_family_definition_overrides = each.value.policy_family_id == null ? null : jsonencode(local.jobs_rules[each.key])
  max_clusters_per_user              = each.value.max_clusters_per_user
  dynamic "libraries" {
    for_each = var.policies[each.key].libraries
    content {
      whl          = lookup(libraries.value, "whl", null)
      jar          = lookup(libraries.value, "jar", null)
      requirements = lookup(libraries.value, "requirements", null)
      dynamic "pypi" {
        for_each = contains(keys(libraries.value), "pypi") ? [libraries.value.pypi] : []
        content {
          package = pypi.value
        }
      }
      dynamic "maven" {
        for_each = contains(keys(libraries.value), "maven") ? [libraries.value.maven] : []
        content {
          coordinates = maven.value
        }
      }
    }
  }
}

resource "databricks_permissions" "bundles_policy" {
  for_each          = var.policies
  cluster_policy_id = databricks_cluster_policy.bundles[each.key].id

  access_control {
    service_principal_name = each.value.bundles_application_id
    permission_level       = "CAN_USE"
  }
}

# Opt-in all-purpose clusters for humans: interactive-<product>, auto-termination enforced.
resource "databricks_cluster_policy" "interactive" {
  for_each                           = local.interactive
  name                               = "interactive-${each.key}"
  definition                         = each.value.policy_family_id == null ? jsonencode(local.interactive_rules[each.key]) : null
  policy_family_id                   = each.value.policy_family_id
  policy_family_definition_overrides = each.value.policy_family_id == null ? null : jsonencode(local.interactive_rules[each.key])
  max_clusters_per_user              = each.value.max_clusters_per_user
  dynamic "libraries" {
    for_each = var.policies[each.key].libraries
    content {
      whl          = lookup(libraries.value, "whl", null)
      jar          = lookup(libraries.value, "jar", null)
      requirements = lookup(libraries.value, "requirements", null)
      dynamic "pypi" {
        for_each = contains(keys(libraries.value), "pypi") ? [libraries.value.pypi] : []
        content {
          package = pypi.value
        }
      }
      dynamic "maven" {
        for_each = contains(keys(libraries.value), "maven") ? [libraries.value.maven] : []
        content {
          coordinates = maven.value
        }
      }
    }
  }
}

resource "databricks_permissions" "interactive_policy" {
  for_each          = local.interactive
  cluster_policy_id = databricks_cluster_policy.interactive[each.key].id

  dynamic "access_control" {
    for_each = toset(each.value.user_groups)
    content {
      group_name       = access_control.value
      permission_level = "CAN_USE"
    }
  }
}
