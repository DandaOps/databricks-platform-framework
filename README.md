# databricks-platform-framework

> **[DandaOps](https://github.com/DandaOps)** · step 2 of 3: Platform — framework (code). The overview, the flow and the order of all repositories are on the [organization page](https://github.com/DandaOps).

Reusable Terraform for a Databricks platform on **Azure** or **AWS**: account identities and
metastores, cloud infrastructure, workspace registration and Unity Catalog / compute / security
inside the workspace.

This repository contains **code only**. All values live in a deployments repository created from
[`databricks-platform-azure-deployments-template`](https://github.com/DandaOps/databricks-platform-azure-deployments-template) or
[`databricks-platform-aws-deployments-template`](https://github.com/DandaOps/databricks-platform-aws-deployments-template).
Its CI checks out this repository at a pinned tag (`cicd.yaml` → `framework.ref`) and runs one
stage at a time.

Prerequisites (identities, OIDC trust, state storage, GitHub environments and variables) are
created by `databricks-bootstrap-framework`.

## Layout

```
modules/
  azure/       resource-group · networking (subnets, NSG, NAT / firewall egress) · storage-account · key-vault
               key-vault-key (CMK) · log-analytics · diagnostic-setting · flow-log · private-dns · private-endpoint
               network-security-perimeter (serverless → lake) · databricks-workspace · access-connector
               data-factory · event-hubs · budget · management-lock · general-access-endpoint
  aws/         vpc · vpc-endpoints · privatelink · s3-bucket · kms-key · iam-cross-account-role · iam-storage-role
               iam-uc-role · iam-service-credential-role · log-delivery · flow-logs · databricks-workspace (mws_*)
               general-access-endpoint
  databricks/  identity · metastore · metastore-assignment · account-settings · cost (usage policies, budgets)
               serverless-network (NCC, network policies) · governance (system tables, allowlist, tag policies)
               workspace-access · workspace-settings · workspace-catalog · unity-catalog · service-credentials
               federation · sharing · received-shares · compute · security · notifications · oauth
               identity-visibility · uc-governance (tags, classification, anomaly detection, ABAC, access requests)
               tag-policy-access · domains · endpoint · disaster-recovery
stages/        <stage>/<cloud> = one Terraform root, one state, fixed partial backend.tf
  1-account/{azure,aws}
  2-cloud/{azure,aws}
  3-registration/{azure,aws}
  4-workspace/{azure,aws}
examples/      azure/ · aws/ — complete deployments configurations, used by the tests
scripts/       check_contracts.py — static contract checks (stages ↔ state keys ↔ YAML ↔ CI)
docs/          provider-coverage.md — every resource of the Databricks provider and where it is covered
```

**Provider coverage:** [docs/provider-coverage.md](docs/provider-coverage.md) lists every resource of the pinned
Databricks provider by documentation category: managed here (Terraform), deployed by the product bundles, or
not used, with the reason (deprecated, legacy, secrets in state, Private Preview, per-user, owned by products).

There is no `main.tf`: files are named after their content or the YAML file they implement
(`networking.yaml` → `networking.tf`), plus `variables.tf`, `outputs.tf`, `versions.tf`, `backend.tf`.

## Stages

| Stage | Runs as | GitHub environments | State (container / key) | Azure | AWS |
|---|---|---|---|---|---|
| **1-account** (once per customer) | `deployer-account` | `account-plan` → `account` | `account` / `1-account.tfstate` | account groups incl. `metastore-admins` (`deployer-account` is a member), extra service principals, one metastore per region (owner `metastore-admins`, optional Delta Sharing scope), lookup of `deployer-<id>` and `bundles-<product>-<env>` by display name, serverless usage policy `bundles-<product>-<env>` per bundles principal, budgets, serverless network policies, account settings (legacy features, Personal Compute), account federation policies, custom OAuth apps (public clients), group visibility filters | same |
| **2-cloud** (per environment) | plan: `reader-<env>` (read-only) · apply: `deployer-<env>` | `<env>-read` → `<env>` | `<env>` / `2-cloud.tfstate` | resource group, VNet + delegated subnets + NSG, explicit egress (NAT gateway or firewall route), ADLS Gen2 lake (soft delete, lifecycle), Key Vault (access policies, for secret scopes), CMK vault + keys, Log Analytics + diagnostic settings, flow logs, workspace (VNet injection, no public IP, back-end/front-end/web-auth Private Link, workspace storage firewall, CMK, compliance profile), access connector (+ file-event roles), private endpoints + DNS, network security perimeter (serverless), Data Factory (managed VNet, Databricks linked service), Event Hubs, budget, delete locks, General Access private endpoint, Cognitive Services OpenAI User for the access connector | VPC, subnets, NAT, security group, VPC endpoints, PrivateLink endpoints (relay, REST), root + lake buckets (TLS only, lifecycle, access logs), KMS keys (lake, workspace CMK), cross-account role (restricted policy), storage configuration role, log delivery bucket/role, flow logs, General Access interface endpoint, cross-account lake access for disaster recovery |
| **3-registration** (per environment) | `deployer-account` | `account-plan` → `account` | `account` / `3-registration/<env>.tfstate` | metastore assignment (imported when Databricks auto-assigned it), `deployer-<env>` → workspace ADMIN, `deployer-account` → USER, metastore grants for `deployer-<env>` (derived from the features used), restrict workspace admins, NCC + private endpoint rules + binding, network policy attachment, General Access endpoint registration, disaster recovery (stable URL, failover group); in the metastore `governance_env`: system table grants, artifact allowlist, tag policies and their assign/manage rules | `mws_credentials`, `mws_storage_configurations`, `mws_networks`, `mws_vpc_endpoint`, `mws_private_access_settings`, `mws_customer_managed_keys`, `mws_workspaces` (classic or serverless), audit log delivery, then the same as Azure |
| **4-workspace** (per environment) | `deployer-<env>` | `<env>-plan` → `<env>` | `<env>` / `4-workspace.tfstate` | groups and `bundles-*` principals → workspace, entitlements, storage credential, external location (file events), catalog `<env>_<product>` (ISOLATED, optional bindings), schema `landing` + EXTERNAL volume `files`, grants, service credentials, federation connections + foreign catalogs, Delta Sharing (governance env), cluster policies `bundles-<product>` (jobs) and `interactive-<product>`, instance pools, SQL warehouses, default serverless compute permissions, secret scopes (Key Vault-backed), notification destinations, workspace conf, IP access lists, token permissions, default namespace, legacy access/DBFS off, AI/BI embedding, workspace catalog lockdown, Settings API v2 settings, restricted sharing groups, base environments, SQL global config, tags / data classification / anomaly detection / ABAC policies / access requests, received-share catalogs, discover domains | same + Unity Catalog IAM role, service credential roles, compliance security profile / enhanced security monitoring / automatic cluster update, password permissions |

On AWS the container is a key prefix in the state bucket (`account/1-account.tfstate`,
`dev/2-cloud.tfstate`, …).

**Why 3-registration is separate:** assigning a metastore and (on AWS) creating a workspace need a
Databricks *account admin*. Keeping it in its own stage means `deployer-<env>` never needs that role.

**Remote state** (read-only, see `remote-state.tf`):

| Stage | Reads |
|---|---|
| 3-registration | `account/1-account.tfstate` (metastore IDs, deployer IDs) · `<env>/2-cloud.tfstate` |
| 4-workspace | `account/1-account.tfstate` (groups, bundles IDs) · `<env>/2-cloud.tfstate` · AWS: `account/3-registration/<env>.tfstate` (workspace URL) |

### Names other repositories rely on

| Name | Used by |
|---|---|
| service principals `deployer-<id>` (`id` ∈ account, dev, test, prod), `bundles-<product>-<env>` | bootstrap creates them, 1-account looks them up |
| catalog `<env>_<product>`, schema `landing`, volume `/Volumes/<env>_<product>/landing/files/` (lake path `landing/<product>/`) | asset bundles, Data Factory |
| cluster policy `bundles-<product>` (job clusters only, CAN_USE for `bundles-<product>-<env>`) | asset bundles |
| SQL warehouse `wh-shared` (same name in every environment, CAN_USE for the products listed in `products`) | asset bundles (`lookup.warehouse`) |
| notification destination `platform-alerts` | asset bundles (`lookup.notification_destination`) |
| serverless usage policy `bundles-<product>-<env>` (the principal's only policy, so it is applied automatically) | asset bundles (serverless jobs and pipelines) |

Metastore-level privileges always use `databricks_grant` (one principal), never `databricks_grants`
(authoritative on a shared securable). The only exception is the workspace catalog lockdown
(`security.yaml workspace_catalog.lock`), a catalog that exists in one workspace only.

## How a stage is run

CI in the deployments repository does this for every stage (no secrets — OIDC only):

```bash
cd framework/stages/<stage>/<cloud>
export TF_VAR_config_dir="$GITHUB_WORKSPACE/deployments" TF_VAR_environment=<env>   # no environment for 1-account
# Azure
terraform init -backend-config="storage_account_name=$TFSTATE_STORAGE_ACCOUNT" \
               -backend-config="container_name=$TFSTATE_CONTAINER" -backend-config="key=<key>"
# AWS
terraform init -backend-config="bucket=$TFSTATE_BUCKET" -backend-config="region=$TFSTATE_REGION" \
               -backend-config="key=$TFSTATE_CONTAINER/<key>"
terraform plan -out=tfplan && terraform apply tfplan     # 2-cloud plan: -lock=false (read-only identity)
```

2-cloud on Azure also needs `TF_VAR_deployer_principal_id` (object ID of `deployer-<env>`, from the
environment variable `DEPLOYER_PRINCIPAL_ID`): the Key Vault access policy and the CMK Crypto Officer role
go to the apply identity, even though the plan is made by the reader.

GitHub environment variables (written by bootstrap):

- Azure: `ARM_CLIENT_ID` · `ARM_TENANT_ID` · `ARM_SUBSCRIPTION_ID` · `TFSTATE_STORAGE_ACCOUNT` · `TFSTATE_CONTAINER` · `DEPLOYER_PRINCIPAL_ID` (not for `account`)
- AWS: `AWS_ROLE_ARN` · `AWS_REGION` · `DATABRICKS_CLIENT_ID` (not in `<env>-read`) · `TFSTATE_BUCKET` · `TFSTATE_REGION` · `TFSTATE_CONTAINER`

`TFSTATE_CONTAINER` equals the identity: `account`, `dev`, `test` or `prod`.

### Least privilege

The complete matrix (which identity runs which step, where least privilege applies, where it does not and
why) is in the [bootstrap framework README](https://github.com/DandaOps/databricks-bootstrap-framework#least-privilege).
What the platform code itself guarantees:

| Rule | Azure | AWS |
|---|---|---|
| 2-cloud is planned read-only | `reader-<env>`: Reader + Key Vault Reader; no caller-identity lookups in 2-cloud (the deployer is passed explicitly) | `reader-<env>`: ReadOnlyAccess; only the caller's account ID is used, never its ARN |
| deployer may only grant what the platform needs | every role assigned here is in bootstrap's `deployer-assignable-roles.json` (contract-checked) | every IAM role of stages 2 and 4 is named `<customer>-<env>-…` and carries the boundary `arn:aws:iam::<account>:policy/<customer>-deployer-<env>-boundary` (`account.yaml` `customer` must equal the bootstrap `customer`) |
| Databricks | `deployer-<env>` gets only the metastore privileges its features need (stage 3, `deployer_features`); `restrict_workspace_admins`; one `bundles-<product>-<env>` per product with its own catalog, cluster policies and usage policy; PATs off | same |

## YAML reference

Every file listed below must exist in every environment. Optional features are opt-in: `enabled: false`,
`null` or an empty map/list keep them off. The template and `examples/azure`, `examples/aws` contain every
key with its default and a short comment. Stage-2 files may also be read by stage 3 and 4.

### Repository root and `account/` → 1-account (and all later stages)

| File | Keys |
|---|---|
| `cicd.yaml` | `framework.repository`, `framework.ref` (tag or commit SHA, never a branch), `runner` (default `ubuntu-latest`; a self-hosted label when the workspace or the stores are private) |
| `account/account.yaml` | `customer`, `cloud` (`azure`\|`aws`), `databricks_account_id`; Azure: `state_storage_account`; AWS: `state_bucket`, `region` · `disable_legacy_features` (new workspaces) · `personal_compute` (`null` = unchanged, `ON`\|`DELEGATE`) · `bundles_budget_policies` (usage policy per bundles principal) |
| `account/identity.yaml` | `groups`, `metastore_admins_group`, `service_principals`, `deployers` (must contain `account` + every environment), `products` · `federation_policies: { <name>: { issuer, audiences, subject_claim } }` (token exchange from your IdP) · `oauth_apps: { <name>: { redirect_urls, scopes, access_token_ttl_in_minutes, refresh_token_ttl_in_minutes } }` (public clients only) · `visibility_filters: { <name>: { regex \| prefix \| external_id } }` |
| `account/metastores.yaml` | `metastores: { <name>: { region, governance_env, deployer_features, delta_sharing, system_tables: { grants, enable }, artifact_allowlist, tag_policies: { <key>: { description, values, assigners, managers } } } }` — `governance_env` is the one environment whose stage 3 manages metastore-wide objects; `deployer_features` (`connections`, `service_credentials`, `sharing`, `providers`, `allowlist`) adds the matching metastore privileges for `deployer-<env>` |
| `account/budgets.yaml` | `budgets: { <name>: { amount_usd, emails, tags, workspace_ids } }` |
| `account/network-policies.yaml` | `network_policies: { <name>: { restriction_mode, enforcement_mode, allowed_domains, allowed_storage } }` (serverless egress) |

### `environments/<env>/` → 2-cloud (and 3, 4)

| File | Azure | AWS |
|---|---|---|
| `general.yaml` | `subscription_id`, `tenant_id`, `location`, `tags` · `budget: { amount, start_date, thresholds, emails }` · `locks` (delete locks) | `aws_account_id`, `region`, `tags` (also workspace `custom_tags`) |
| `networking.yaml` | `vnet_cidr`, `public_subnet`, `private_subnet`, `private_endpoints: { enabled, subnet }` · `egress: { type: nat\|firewall\|none, firewall_ip }` · `serverless_access: none\|nsp`, `serverless_service_tags` | `vpc_cidr`, `azs`, `private_subnets` (/17–/26, one per AZ, ≥ 2), `nat_gateway`, `public_subnet`, `vpc_endpoints.enabled` · `cross_account_policy: restricted\|customer` · `privatelink: { enabled, service_names: { rest, relay }, endpoint_subnets, public_access, front_end }` · `flow_logs: { enabled, destination, retention_days }` |
| `storage.yaml` | `lake_account_name`, `replication` · `file_events` (access connector roles) · `access_connector_identity` · `infrastructure_encryption` · `soft_delete: { blob_days, container_days }` · `lifecycle_rules` | `root_bucket`, `lake_bucket` · `workspace_catalog_role` · `deny_insecure_transport` · `noncurrent_version_expiration_days` · `access_logs: { enabled, bucket }` |
| `key-vault.yaml` / `kms.yaml` | `enabled`, `name`, `purge_protection`, `permission_model` (`access_policy` — required for Key Vault-backed scopes), `azure_databricks_sp_object_id` · `cmk: { enabled, key_vault_name, managed_services, managed_disks, dbfs_root, rotate_after, firewall }` | `enabled`, `alias` (lake SSE-KMS) · `workspace_cmk: { enabled, alias, managed_services, storage }` |
| `monitoring.yaml` | `log_analytics: { enabled, name, retention_days }` · `diagnostics: { workspace, lake, key_vault, cmk_vault, data_factory, event_hubs, network_security_perimeter }` · `flow_logs: { enabled, … }` | `log_delivery: { enabled, bucket }` (audit logs; usage data comes from system tables) |
| `databricks.yaml` | `workspace_name`, `sku`, `metastore`, `metastore_auto_assigned` · `private_link: { back_end, front_end, browser_authentication, public_network_access }` · `workspace_storage: { firewall, name, sku, infrastructure_encryption }` · `compliance: { compliance_security_profile, standards, enhanced_security_monitoring, automatic_cluster_update }` | `workspace_name`, `pricing_tier`, `metastore` · `compute_mode: CLASSIC\|SERVERLESS` |
| `databricks.yaml` | Azure only: `azure_openai_accounts` (resource IDs; Cognitive Services OpenAI User for the access connector) | — |
| `databricks.yaml` (read by 3-registration) | `restrict_workspace_admins`, `disable_gov_tag_creation`, `network_policy`, `serverless: { ncc, private_endpoints }` | same |
| `general-access.yaml` | `general_access: { enabled, private_link_service_id, account_host, resource_guid }` | `general_access: { enabled, service_name, account_host, allowed_cidrs }` |
| `disaster-recovery.yaml` | `disaster_recovery: { enabled, primary, replicate_workspace_assets, stable_url, catalogs, replica_prefix, serverless_private_endpoints }` | same + `partner: { environment, aws_account_id, lake_bucket, kms_key_arn }` |
| `data-factory.yaml` | `enabled`, `name`, `public_network_enabled`, `managed_vnet`, `managed_private_endpoints`, `databricks_linked_service: { enabled, … }` | — |
| `event-hubs.yaml` | `enabled`, `namespace_name`, `sku`, `capacity`, `hubs` | — |

Irreversible or replace-on-change settings are marked in the template comments: compliance security
profile, CMK for managed services and AWS storage, infrastructure encryption, workspace storage name/SKU.
Set them before the first apply.

Private networking:
- Azure: `networking.private_endpoints.enabled` adds private endpoints for the lake (dfs, blob) and Key Vault
  and denies public traffic. The access connector and trusted services are allowed. Serverless compute reaches
  the lake through `serverless_access: nsp` or an NCC private endpoint (`databricks.yaml serverless`). The NCC
  endpoint must be approved on the storage account.
- Azure workspace: `private_link.back_end` (compute → control plane), `front_end` (users → workspace),
  `browser_authentication` (SSO callback, one per region) and `public_network_access`.
- AWS: `privatelink.enabled` creates the relay and REST VPC endpoints. `public_access: true` keeps the
  workspace reachable for GitHub-hosted runners.
- Without public access, CI needs a runner inside the network (`cicd.yaml` → `runner`).

`metastore_auto_assigned: true`: set it when Databricks attached the region's metastore to the new
workspace by itself. 3-registration then imports the assignment instead of creating it.

### `environments/<env>/` → 4-workspace

| File | Keys |
|---|---|
| `unity-catalog.yaml` | `catalogs: { <product>: { reader_groups, owner, predictive_optimization, bindings, tags, landing_tags, data_classification, anomaly_detection, access_requests, policies } }` → catalog `<env>_<product>` · `bundles_privileges`, `reader_privileges`, `browse_principals` · `lake_bindings` · `file_events` · `catalog_tags` · AWS: `object_tagging` · `service_credentials`, `connections` (Lakehouse Federation; with `product`/`schema` a schema-level connection, e.g. MCP over HTTP), `sharing` (Delta Sharing, governance env), `received_shares: { <name>: { provider, share, reader_groups, products } }`, `domains` (governance env) |
| `compute.yaml` | `policies: { <product>: { node_types, max_workers, max_clusters_per_user, policy_family_id, instance_pools, libraries, interactive: { enabled, user_groups, autotermination_minutes } } }` · `instance_pools: { <name>: { node_type, …, alternate_node_types, availability } }` · `warehouses: { <name>: { size, max_clusters, serverless, warehouse_type (PRO\|CLASSIC\|REALTIME), enable_photon, spot_instance_policy, statement_timeout, channel, max_dbu, tags, user_groups, products } }` · `serverless_compute` · `base_environments: { <id>: { type, filepath, … } }`, `default_base_environment: { cpu, gpu }` · `sql_global_config: { enabled, security_policy, sql_config_params }` · AWS: `regional_endpoints` |
| `security.yaml` | `workspace_access`, `entitlements`, `bundles_sql_access`, `ip_access_lists` (`{}` = off), `workspace_conf` (PATs off by default), `token_users`, AWS: `password_users` · `secret_scopes: { <name>: { key_vault (Azure), acls, products } }` · `workspace_catalog: { name, lock, grants }` · `legacy: { default_catalog, disable_access, disable_dbfs }` · `aibi_embedding` · `notification_destinations: { <name>: { type, emails } }`, `notification_secrets_version` · `settings_v2` (Settings API v2 keys without their own key) · `restricted_sharing_groups` · AWS: `compliance: { security_profile, enhanced_security_monitoring, automatic_cluster_update }` |

Lakehouse Federation secrets are never stored in YAML, and CI passes no secrets. Use `{{secrets/…}}`
references to a secret scope. The optional `connection_secrets` variable (write-only, kept out of state)
is for runs that supply `TF_VAR_connection_secrets` themselves, at both plan and apply. The same applies to
`TF_VAR_notification_secrets` (URLs and keys of Slack, Microsoft Teams, webhook and PagerDuty destinations).
Without them, keep notification destinations on `type: email`.

Order and prerequisites worth knowing:
- Governed tags (`metastores.yaml tag_policies`, stage 3) must exist before stage 4 assigns their values; tag
  values outside the policy fail the apply.
- ABAC `policies` reference row filter / column mask functions that must already exist; the principals
  they apply to need `EXECUTE` on them.
- Base environments: the YAML spec file at `filepath` must exist in the workspace or a volume (the build
  fails otherwise); with a restricted serverless network policy allow PyPI or your private index.
- Disaster recovery is gated: Databricks enables it for the account and both workspaces need the Mission
  Critical add-on. The secondary is an extra environment in another region (see Adding an environment);
  its stage 3 creates the stable URL after stages 2–4 of both environments ran. On AWS copy `kms_key_arn` after the partner's stage 2.

## Adding an environment

1. Bootstrap: add the environment (identities `deployer-<env>` and `reader-<env>`, GitHub environments
   `<env>-read`, `<env>-plan` and `<env>`, state container/prefix `<env>`, `bundles-<product>-<env>`).
2. Deployments repository: copy `environments/<env>/` from an existing one and adjust the values;
   add `<env>` to `deployers` in `account/identity.yaml`.
3. Deployments repository: add the three jobs `<env>-2`, `<env>-3`, `<env>-4` to
   `.github/workflows/platform.yml` and the environment to `ENVS` in the detect step. Until then
   detect fails on purpose for an unknown `environments/<env>/` folder.

Adding a product: add it to `products` in `identity.yaml` and to `unity-catalog.yaml` /
`compute.yaml` of each environment (bootstrap creates `bundles-<product>-<env>`).

## Using modules directly

The stages are the supported entry point: they read the YAML of a deployments repository and wire every
module together. Each module under `modules/` can also be used on its own, pinned by tag like a registry
module:

```text
source = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/<cloud>/<module>?ref=v0.1.0"
```

`<cloud>` is `azure`, `aws` or `databricks`. Modules declare their required providers but configure none,
so the caller configures the providers. Inputs and outputs are in each module's `variables.tf` and
`outputs.tf`. The examples below follow the same order as the stages. Replace the customer prefix, IDs,
CIDRs and regions with your own values.

### Azure environment: network, lake, workspace (as in 2-cloud)

```hcl
terraform {
  required_version = ">= 1.10"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 5.16" }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "22222222-2222-2222-2222-222222222222"
  resource_providers_to_register = [
    "Microsoft.Databricks", "Microsoft.Storage", "Microsoft.Network", "Microsoft.KeyVault",
    "Microsoft.OperationalInsights", "Microsoft.Insights", "Microsoft.DataFactory",
  ]
}

module "resource_group" {
  source   = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/resource-group?ref=v0.1.0"
  name     = "rg-pure-dev-platform"
  location = "westeurope"
}

module "networking" {
  source                       = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/networking?ref=v0.1.0"
  name                         = "pure-dev"
  resource_group_name          = module.resource_group.name
  location                     = module.resource_group.location
  vnet_cidr                    = "10.10.0.0/16"
  public_subnet_cidr           = "10.10.1.0/24"
  private_subnet_cidr          = "10.10.2.0/24"
  private_endpoint_subnet_cidr = "10.10.3.0/24"
}

module "lake" {
  source              = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/storage-account?ref=v0.1.0"
  name                = "stpuredevlake"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  containers          = ["lake"]
  network_rules       = { resource_access_ids = [module.access_connector.id] }
}

module "access_connector" {
  source              = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/access-connector?ref=v0.1.0"
  name                = "dac-pure-dev"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  storage_accounts    = { lake = module.lake.id }
}

module "log_analytics" {
  source              = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/log-analytics?ref=v0.1.0"
  name                = "log-pure-dev"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
}

module "key_vault" {
  source              = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/key-vault?ref=v0.1.0"
  name                = "kv-pure-dev"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  tenant_id           = "dddddddd-dddd-dddd-dddd-dddddddddddd"
}

module "workspace" {
  source                            = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/databricks-workspace?ref=v0.1.0"
  name                              = "dbw-pure-dev"
  resource_group_name               = module.resource_group.name
  location                          = module.resource_group.location
  managed_resource_group_name       = "rg-pure-dev-databricks-managed"
  virtual_network_id                = module.networking.vnet_id
  public_subnet_name                = module.networking.public_subnet_name
  private_subnet_name               = module.networking.private_subnet_name
  public_subnet_nsg_association_id  = module.networking.public_subnet_nsg_association_id
  private_subnet_nsg_association_id = module.networking.private_subnet_nsg_association_id
  diagnostics_enabled               = true
  log_analytics_workspace_id        = module.log_analytics.id
}

module "private_dns" {
  source              = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/private-dns?ref=v0.1.0"
  name                = "pure-dev"
  resource_group_name = module.resource_group.name
  virtual_network_id  = module.networking.vnet_id
  zones               = ["privatelink.dfs.core.windows.net"]
}

module "lake_dfs_endpoint" {
  source              = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/private-endpoint?ref=v0.1.0"
  name                = "pure-dev-lake-dfs"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  subnet_id           = module.networking.private_endpoint_subnet_id
  resource_id         = module.lake.id
  subresource         = "dfs"
  private_dns_zone_id = module.private_dns.zone_ids["privatelink.dfs.core.windows.net"]
}

module "data_factory" {
  source                  = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/azure/data-factory?ref=v0.1.0"
  name                    = "adf-pure-dev"
  resource_group_name     = module.resource_group.name
  location                = module.resource_group.location
  lake_storage_account_id = module.lake.id
}
```

### AWS environment: network, buckets, IAM, workspace (as in 2-cloud and 3-registration)

```hcl
terraform {
  required_version = ">= 1.10"
  required_providers {
    aws        = { source = "hashicorp/aws", version = "~> 6.75" }
    databricks = { source = "databricks/databricks", version = "~> 1.147" }
  }
}

provider "aws" {
  region = "eu-central-1"
}

provider "databricks" {
  host       = "https://accounts.cloud.databricks.com"
  account_id = "00000000-0000-0000-0000-000000000000"
}

module "vpc" {
  source          = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/vpc?ref=v0.1.0"
  name            = "pure-dev"
  cidr            = "10.20.0.0/16"
  azs             = ["eu-central-1a", "eu-central-1b"]
  private_subnets = ["10.20.1.0/24", "10.20.2.0/24"]
  public_subnet   = "10.20.0.0/24"
}

module "vpc_endpoints" {
  source            = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/vpc-endpoints?ref=v0.1.0"
  name              = "pure-dev"
  region            = "eu-central-1"
  vpc_id            = module.vpc.vpc_id
  subnet_ids        = module.vpc.private_subnet_ids
  route_table_ids   = [module.vpc.private_route_table_id]
  security_group_id = module.vpc.security_group_id
}

module "kms" {
  source = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/kms-key?ref=v0.1.0"
  alias  = "pure-dev-lake"
}

data "databricks_aws_bucket_policy" "root" {
  bucket = "pure-dev-root"
}

module "root_bucket" {
  source        = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/s3-bucket?ref=v0.1.0"
  name          = "pure-dev-root"
  versioning    = false
  attach_policy = true
  policy_json   = data.databricks_aws_bucket_policy.root.json
}

module "lake_bucket" {
  source      = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/s3-bucket?ref=v0.1.0"
  name        = "pure-dev-lake"
  kms_key_arn = module.kms.arn
}

module "cross_account_role" {
  source                = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/iam-cross-account-role?ref=v0.1.0"
  name                  = "pure-dev-databricks-cross-account"
  databricks_account_id = "00000000-0000-0000-0000-000000000000"
}

module "log_delivery" {
  source                = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/log-delivery?ref=v0.1.0"
  bucket_name           = "pure-dev-audit-logs"
  role_name             = "pure-dev-databricks-log-delivery"
  databricks_account_id = "00000000-0000-0000-0000-000000000000"
}

module "workspace" {
  source                 = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/databricks-workspace?ref=v0.1.0"
  databricks_account_id  = "00000000-0000-0000-0000-000000000000"
  workspace_name         = "pure-dev"
  region                 = "eu-central-1"
  cross_account_role_arn = module.cross_account_role.arn
  root_bucket            = module.root_bucket.bucket
  vpc_id                 = module.vpc.vpc_id
  subnet_ids             = module.vpc.private_subnet_ids
  security_group_id      = module.vpc.security_group_id
  log_delivery = {
    role_arn = module.log_delivery.role_arn
    bucket   = module.log_delivery.bucket
  }
}
```

The stages split this example in two. The AWS resources are created in 2-cloud by `deployer-<env>`;
the workspace is created in 3-registration with the account-level provider of `deployer-account`.

### Databricks account: groups, service principal lookups, metastore (as in 1-account)

```hcl
terraform {
  required_version = ">= 1.10"
  required_providers {
    databricks = { source = "databricks/databricks", version = "~> 1.147" }
  }
}

# Azure: https://accounts.azuredatabricks.net · AWS: https://accounts.cloud.databricks.com
provider "databricks" {
  host       = "https://accounts.azuredatabricks.net"
  account_id = "00000000-0000-0000-0000-000000000000"
}

# Service principals deployer-<id> and bundles-<product>-<env> must already exist (created by bootstrap).
module "identity" {
  source    = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/identity?ref=v0.1.0"
  groups    = ["platform-admins", "data-engineers", "data-analysts"]
  deployers = ["account", "dev", "test", "prod"]
  bundles   = ["sales-dev", "sales-test", "sales-prod"]
}

module "metastore" {
  source      = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/metastore?ref=v0.1.0"
  metastores  = { "pure-westeurope" = { region = "westeurope" } }
  owner_group = module.identity.metastore_admins_group
}
```

### Registration: metastore assignment and workspace roles (as in 3-registration)

This module needs two Databricks providers: the account and the new workspace.

```hcl
terraform {
  required_version = ">= 1.10"
  required_providers {
    databricks = { source = "databricks/databricks", version = "~> 1.147" }
  }
}

provider "databricks" {
  alias      = "account"
  host       = "https://accounts.azuredatabricks.net"
  account_id = "00000000-0000-0000-0000-000000000000"
}

provider "databricks" {
  alias = "workspace"
  host  = "https://adb-1234567890123456.7.azuredatabricks.net"
}

module "registration" {
  source = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/metastore-assignment?ref=v0.1.0"
  providers = {
    databricks.account   = databricks.account
    databricks.workspace = databricks.workspace
  }
  workspace_id                = 1234567890123456
  metastore_id                = "11111111-2222-3333-4444-555555555555"
  deployer_env_id             = 1111111111111111
  deployer_env_application_id = "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"
  deployer_account_id         = 2222222222222222
}
```

If Databricks assigned the regional metastore automatically, import it first:
`databricks_metastore_assignment.this`, ID `<workspace_id>|<metastore_id>`. This is what the stage does
with `metastore_auto_assigned: true`.

### Workspace on Azure: access, Unity Catalog, compute, security (as in 4-workspace)

```hcl
terraform {
  required_version = ">= 1.10"
  required_providers {
    databricks = { source = "databricks/databricks", version = "~> 1.147" }
  }
}

provider "databricks" {
  host = "https://adb-1234567890123456.7.azuredatabricks.net"
}

locals {
  bundles = { sales = "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb" } # product → application ID of bundles-<product>-dev
}

module "workspace_access" {
  source             = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/workspace-access?ref=v0.1.0"
  groups             = { "platform-admins" = "ADMIN", "data-engineers" = "USER", "data-analysts" = "USER" }
  service_principals = local.bundles
}

module "unity_catalog" {
  source                    = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/unity-catalog?ref=v0.1.0"
  customer                  = "pure"
  environment               = "dev"
  lake_url                  = "abfss://lake@stpuredevlake.dfs.core.windows.net/"
  azure_access_connector_id = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-pure-dev-platform/providers/Microsoft.Databricks/accessConnectors/dac-pure-dev"
  products = {
    sales = { bundles_application_id = local.bundles["sales"], reader_groups = ["data-analysts"] }
  }
  depends_on = [module.workspace_access]
}

module "compute" {
  source      = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/compute?ref=v0.1.0"
  environment = "dev"
  policies = {
    sales = {
      node_types             = ["Standard_D4ds_v5"]
      max_workers            = 4
      bundles_application_id = local.bundles["sales"]
      user_groups            = ["data-engineers"]
    }
  }
  warehouses = {
    analytics = { user_groups = ["data-analysts"] }
  }
  depends_on = [module.workspace_access]
}

module "security" {
  source = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/security?ref=v0.1.0"
  workspace_conf = {
    enableTokensConfig   = "true"
    maxTokenLifetimeDays = "90"
  }
  ip_access_lists = {
    office = { cidrs = ["203.0.113.0/24"] }
  }
  secret_scopes = {
    platform = {
      key_vault_id  = "/subscriptions/22222222-2222-2222-2222-222222222222/resourceGroups/rg-pure-dev-platform/providers/Microsoft.KeyVault/vaults/kv-pure-dev"
      key_vault_uri = "https://kv-pure-dev.vault.azure.net/"
      acls          = { "data-engineers" = "READ" }
    }
  }
  depends_on = [module.workspace_access]
}
```

### Workspace on AWS: Unity Catalog with its IAM role (as in 4-workspace)

The storage credential and the IAM role reference each other. The role ARN is built from its name, so
there is no dependency cycle.

```hcl
terraform {
  required_version = ">= 1.10"
  required_providers {
    aws        = { source = "hashicorp/aws", version = "~> 6.75" }
    databricks = { source = "databricks/databricks", version = "~> 1.147" }
  }
}

provider "aws" {
  region = "eu-central-1"
}

provider "databricks" {
  host = "https://pure-dev.cloud.databricks.com"
}

locals {
  aws_account_id = "222222222222"
  uc_role_name   = "pure-dev-databricks-uc"
}

module "unity_catalog" {
  source                     = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/databricks/unity-catalog?ref=v0.1.0"
  customer                   = "pure"
  environment                = "dev"
  lake_url                   = "s3://pure-dev-lake/"
  aws_iam_role_arn           = "arn:aws:iam::${local.aws_account_id}:role/${local.uc_role_name}"
  credential_name_when_ready = module.uc_role.credential_name
  products = {
    sales = { bundles_application_id = "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb" }
  }
}

module "uc_role" {
  source                = "git::https://github.com/DandaOps/databricks-platform-framework.git//modules/aws/iam-uc-role?ref=v0.1.0"
  name                  = local.uc_role_name
  aws_account_id        = local.aws_account_id
  bucket_name           = "pure-dev-lake"
  kms_key_arn           = "arn:aws:kms:eu-central-1:222222222222:key/33333333-3333-3333-3333-333333333333"
  external_id           = module.unity_catalog.storage_credential_external_id
  ready_credential_name = module.unity_catalog.storage_credential_name
}
```

The names that other repositories rely on are listed in [Names other repositories rely on](#names-other-repositories-rely-on).
Keep them when you compose modules yourself, otherwise the bundles will not find their catalog and policy.

## Development

Tested versions: Terraform 1.17.2; providers `databricks` 1.147.1, `azurerm` 5.16.0, `aws` 6.75.0. Modules declare
`~> 1.147` / `~> 5.16` / `~> 6.75` (a floor, no major upgrade). The exact builds are in the `.terraform.lock.hcl` of
each stage root, and CI runs `terraform init -lockfile=readonly`, so nothing upgrades by itself.

```bash
cd stages/2-cloud/azure
terraform init -backend=false
terraform validate
terraform test                     # mock providers, examples/azure configuration
python3 scripts/check_contracts.py # from the repository root; optional: path(s) to a deployments repo
```

Releases are tags (`v0.1.0`, …). Deployments repositories move to a new version by changing
`framework.ref` in `cicd.yaml`, which re-plans every stage.

## Upgrading Terraform and providers

Upgrades are made here, released as a new tag, and reach customers only when they change `framework.ref`.

1. Read the release notes since the locked version (breaking changes, deprecations, new resources):
   [databricks](https://github.com/databricks/terraform-provider-databricks/blob/main/CHANGELOG.md),
   [azurerm](https://github.com/hashicorp/terraform-provider-azurerm/blob/main/CHANGELOG.md),
   [aws](https://github.com/hashicorp/terraform-provider-aws/blob/main/CHANGELOG.md),
   [Terraform](https://github.com/hashicorp/terraform/releases).
2. If the code needs a newer feature, raise the floor in **every** `versions.tf` (modules and stages use the
   same constraint), e.g. `~> 1.147` → `~> 1.150`. A new major version is a separate, reviewed change.
3. Update the lock file of every stage root, with hashes for the platforms people and runners use:
   ```bash
   for d in stages/*/*/; do
     terraform -chdir="$d" init -upgrade -backend=false -input=false
     terraform -chdir="$d" providers lock -platform=linux_amd64 -platform=linux_arm64 \
       -platform=darwin_amd64 -platform=darwin_arm64 -platform=windows_amd64
   done
   ```
4. Test everything. `validate` must print no deprecation warnings:
   ```bash
   for d in stages/*/*/; do terraform -chdir="$d" validate && terraform -chdir="$d" test; done
   for d in modules/*/*/; do terraform -chdir="$d" init -backend=false -input=false >/dev/null && terraform -chdir="$d" validate; done
   python3 scripts/check_contracts.py
   ```
   (`modules/databricks/metastore-assignment` needs aliased providers and is validated through 3-registration.)
5. Databricks provider: classify its new resources. Clone the docs of the new version, then run:
   ```bash
   git clone --depth 1 --branch v<version> https://github.com/databricks/terraform-provider-databricks /tmp/tpd
   python3 scripts/provider_coverage.py --docs /tmp/tpd/docs
   ```
   Every `UNCLASSIFIED` resource gets a module here, a bundle resource in the asset-bundles template, or an
   entry in `EXCLUDED` with the reason. Commit `docs/provider-coverage.md`. The sibling repositories
   `databricks-bootstrap-framework` and `databricks-asset-bundles-framework` must be checked out next to this one.
6. Terraform itself: change `terraform_version` in `.github/workflows/ci.yml` and in the workflows of both
   platform deployments templates (they must stay identical). Raise `required_version` only when a new
   language feature is used.
7. Release: tag `vX.Y.Z` and list the provider and Terraform versions in the release notes. A version that
   adds resources or changes defaults is a minor release; one that needs manual steps is noted as such.

Rolling back is a pull request that sets the previous `framework.ref`. After an apply with a newer provider
the state may already use the newer schema, which an older provider cannot read. Upgrade `dev` first and
look at its plans and apply before `test` and `prod` follow (the CI chain applies in that order).

## License

Proprietary — all rights reserved. See [LICENSE](LICENSE). Commercial licensing on request: https://github.com/DandaOps
