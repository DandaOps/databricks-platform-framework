# Databricks provider coverage

Every resource of the pinned `databricks/databricks` provider (1.147.1), grouped like the
[provider documentation](https://registry.terraform.io/providers/databricks/databricks/latest/docs), and where
DandaOps covers it: the platform (Terraform), the product bundles (Declarative Automation Bundles), or not used
with the reason. Regenerate with `scripts/provider_coverage.py` after every provider upgrade; a resource
that is not classified fails the check.

Terraform: 78 · bundles: 30 · not used: 79 · total: 187


## AI Search

| Resource | Coverage |
|---|---|
| `databricks_ai_search_endpoint` | not used: bundles still use vector_search_endpoints / vector_search_indexes (same service) |
| `databricks_ai_search_index` | not used: bundles still use vector_search_endpoints / vector_search_indexes (same service) |

## AI/BI

| Resource | Coverage |
|---|---|
| `databricks_genie_agent` | not used: Private Preview (needs enablement by Databricks) |

## Agent Bricks

| Resource | Coverage |
|---|---|
| `databricks_agent_kit_managed_memory_entry` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |
| `databricks_agent_kit_managed_memory_store` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |
| `databricks_agent_kit_session` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |
| `databricks_agent_kit_session_store` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |
| `databricks_knowledge_assistant` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |
| `databricks_knowledge_assistant_knowledge_source` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |
| `databricks_supervisor_agent` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |
| `databricks_supervisor_agent_tool` | not used: Agent Bricks (Beta): product-level agents, not platform configuration |

## Apps

| Resource | Coverage |
|---|---|
| `databricks_app` | bundles: `apps` |
| `databricks_app_space` | not used: Beta, not part of the platform baseline |
| `databricks_apps_settings_custom_template` | not used: Private Preview (needs enablement by Databricks) |

## Billing

| Resource | Coverage |
|---|---|
| `databricks_budget` | Terraform: modules/databricks/cost |
| `databricks_budget_policy` | Terraform: modules/databricks/cost |

## Compute

| Resource | Coverage |
|---|---|
| `databricks_cluster` | bundles: `jobs (job clusters) / clusters` |
| `databricks_cluster_policy` | Terraform: modules/databricks/compute |
| `databricks_instance_pool` | Terraform: modules/databricks/compute |
| `databricks_job` | bundles: `jobs` |
| `databricks_library` | bundles: `jobs (task libraries)` |
| `databricks_pipeline` | bundles: `pipelines` |

## Data Classification

| Resource | Coverage |
|---|---|
| `databricks_data_classification_catalog_config` | Terraform: modules/databricks/uc-governance |

## Data Quality Monitoring

| Resource | Coverage |
|---|---|
| `databricks_data_quality_monitor` | Terraform: modules/databricks/uc-governance |
| `databricks_data_quality_refresh` | not used: starts a monitor refresh run: an operation, not configuration |

## Database Instances

| Resource | Coverage |
|---|---|
| `databricks_database_database_catalog` | not used: Private Preview (needs enablement by Databricks) |
| `databricks_database_instance` | not used: Database Instances (Public Preview) are superseded by Lakebase Postgres (postgres_* in bundles) |
| `databricks_database_synced_database_table` | not used: Private Preview (needs enablement by Databricks) |

## Databricks SQL

| Resource | Coverage |
|---|---|
| `databricks_alert` | bundles: `alerts` |
| `databricks_alert_v2` | bundles: `alerts` |
| `databricks_query` | bundles: `dashboards / jobs (SQL tasks)` |
| `databricks_sql_alert` | not used: deprecated legacy Databricks SQL objects (use alerts, dashboards) |
| `databricks_sql_dashboard` | not used: deprecated legacy Databricks SQL objects (use alerts, dashboards) |
| `databricks_sql_endpoint` | Terraform: modules/databricks/compute |
| `databricks_sql_global_config` | Terraform: modules/databricks/compute |
| `databricks_sql_query` | not used: deprecated legacy Databricks SQL objects (use alerts, dashboards) |
| `databricks_sql_visualization` | not used: deprecated legacy Databricks SQL objects (use alerts, dashboards) |
| `databricks_sql_widget` | not used: deprecated legacy Databricks SQL objects (use alerts, dashboards) |
| `databricks_warehouses_default_warehouse_override` | not used: per-user preference (Beta) |

## Delta Sharing

| Resource | Coverage |
|---|---|
| `databricks_provider` | not used: token providers only (bearer token in state); Databricks-to-Databricks providers are created automatically and mounted via unity-catalog.yaml received_shares |
| `databricks_recipient` | Terraform: modules/databricks/sharing |
| `databricks_share` | Terraform: modules/databricks/sharing |

## Deployment

| Resource | Coverage |
|---|---|
| `databricks_instance_profile` | not used: AWS instance profiles are legacy data access; Unity Catalog storage credentials are used |
| `databricks_mws_credentials` | Terraform: modules/aws/databricks-workspace |
| `databricks_mws_customer_managed_keys` | Terraform: modules/aws/databricks-workspace |
| `databricks_mws_ncc_binding` | Terraform: modules/databricks/serverless-network |
| `databricks_mws_ncc_private_endpoint_rule` | Terraform: modules/databricks/disaster-recovery, modules/databricks/serverless-network |
| `databricks_mws_network_connectivity_config` | Terraform: modules/databricks/serverless-network |
| `databricks_mws_networks` | Terraform: modules/aws/databricks-workspace |
| `databricks_mws_private_access_settings` | Terraform: modules/aws/databricks-workspace |
| `databricks_mws_storage_configurations` | Terraform: modules/aws/databricks-workspace |
| `databricks_mws_vpc_endpoint` | Terraform: modules/aws/databricks-workspace |
| `databricks_mws_workspaces` | Terraform: modules/aws/databricks-workspace |

## Disaster Recovery

| Resource | Coverage |
|---|---|
| `databricks_disaster_recovery_failover_group` | Terraform: modules/databricks/disaster-recovery |
| `databricks_disaster_recovery_stable_url` | Terraform: modules/databricks/disaster-recovery |

## Domains

| Resource | Coverage |
|---|---|
| `databricks_domain` | Terraform: modules/databricks/domains |

## Environments

| Resource | Coverage |
|---|---|
| `databricks_environments_default_workspace_base_environment` | Terraform: modules/databricks/compute |
| `databricks_environments_workspace_base_environment` | Terraform: modules/databricks/compute |

## Identity and Access Management

| Resource | Coverage |
|---|---|
| `databricks_account_iam_direct_group_member_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_account_iam_group_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_account_iam_identity_visibility_filter_v2` | Terraform: modules/databricks/identity-visibility |
| `databricks_account_iam_service_principal_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_account_iam_user_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_account_iam_workspace_assignment_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_assume_group_restricted_sharing_group` | Terraform: modules/databricks/workspace-settings |
| `databricks_workspace_iam_direct_group_member_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_workspace_iam_group_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_workspace_iam_service_principal_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_workspace_iam_user_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_workspace_iam_workspace_assignment_v2` | not used: v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment) |
| `databricks_workspace_iam_workspace_identity_detail_v2` | not used: import-only singleton to deactivate a principal; an operational action, not configuration |

## Lakewatch

| Resource | Coverage |
|---|---|
| `databricks_lakewatch_alert_config` | not used: Lakewatch (Beta): security analytics product, configured by the security team |
| `databricks_lakewatch_common_config` | not used: Lakewatch (Beta): security analytics product, configured by the security team |
| `databricks_lakewatch_datasource` | not used: Lakewatch (Beta): security analytics product, configured by the security team |
| `databricks_lakewatch_datasource_config` | not used: Lakewatch (Beta): security analytics product, configured by the security team |
| `databricks_lakewatch_parser` | not used: Lakewatch (Beta): security analytics product, configured by the security team |
| `databricks_lakewatch_parser_version` | not used: Lakewatch (Beta): security analytics product, configured by the security team |
| `databricks_lakewatch_rule` | not used: Lakewatch (Beta): security analytics product, configured by the security team |
| `databricks_lakewatch_rule_config` | not used: Lakewatch (Beta): security analytics product, configured by the security team |

## Log Delivery

| Resource | Coverage |
|---|---|
| `databricks_mws_log_delivery` | Terraform: modules/aws/databricks-workspace |

## MLflow

| Resource | Coverage |
|---|---|
| `databricks_mlflow_experiment` | bundles: `experiments` |
| `databricks_mlflow_model` | not used: workspace model registry is legacy (models in Unity Catalog) |
| `databricks_mlflow_webhook` | not used: workspace model registry is legacy (models in Unity Catalog) |

## Machine Learning

| Resource | Coverage |
|---|---|
| `databricks_feature_engineering_feature` | bundles: `features` |
| `databricks_materialized_features_feature_tag` | not used: Private Preview (needs enablement by Databricks) |
| `databricks_online_store` | not used: Private Preview (needs enablement by Databricks) |

## Mosaic AI Vector Search

| Resource | Coverage |
|---|---|
| `databricks_vector_search_endpoint` | bundles: `vector_search_endpoints` |
| `databricks_vector_search_index` | bundles: `vector_search_indexes` |

## OAuth

| Resource | Coverage |
|---|---|
| `databricks_account_federation_policy` | Terraform: modules/databricks/oauth |
| `databricks_custom_app_integration` | Terraform: modules/databricks/oauth |
| `databricks_service_principal_federation_policy` | Terraform: bootstrap: modules/databricks/service-principal |

## Postgres

| Resource | Coverage |
|---|---|
| `databricks_postgres_branch` | bundles: `postgres_branches` |
| `databricks_postgres_catalog` | not used: it creates a Unity Catalog catalog, which products may not do (name contract); synced tables go into the product catalog instead |
| `databricks_postgres_cdf_config` | not used: Beta, not part of the platform baseline |
| `databricks_postgres_data_api` | not used: Private Preview (needs enablement by Databricks) |
| `databricks_postgres_database` | bundles: `postgres_databases` |
| `databricks_postgres_endpoint` | bundles: `postgres_endpoints` |
| `databricks_postgres_project` | bundles: `postgres_projects` |
| `databricks_postgres_role` | bundles: `postgres_roles` |
| `databricks_postgres_snapshot_schedule` | bundles: `postgres_snapshot_schedules` |
| `databricks_postgres_synced_table` | bundles: `postgres_synced_tables` |

## Provisioning

| Resource | Coverage |
|---|---|
| `databricks_endpoint` | Terraform: modules/databricks/endpoint |
| `databricks_private_network_gateway` | not used: Private Preview (needs enablement by Databricks) |

## Quality Monitor

| Resource | Coverage |
|---|---|
| `databricks_lakehouse_monitor` | not used: deprecated (quality_monitor / data_quality_monitor) |
| `databricks_quality_monitor` | bundles: `quality_monitors` |
| `databricks_quality_monitor_v2` | not used: deprecated (quality_monitor / data_quality_monitor) |

## Sandbox

| Resource | Coverage |
|---|---|
| `databricks_sandbox` | not used: Beta, not part of the platform baseline |

## Security

| Resource | Coverage |
|---|---|
| `databricks_access_control_rule_set` | Terraform: modules/databricks/cost, modules/databricks/tag-policy-access |
| `databricks_entitlements` | Terraform: modules/databricks/workspace-access |
| `databricks_group` | Terraform: modules/databricks/identity |
| `databricks_group_instance_profile` | not used: AWS instance profiles are legacy data access; Unity Catalog storage credentials are used |
| `databricks_group_member` | Terraform: modules/databricks/identity |
| `databricks_group_role` | not used: AWS instance profiles are legacy data access; Unity Catalog storage credentials are used |
| `databricks_ip_access_list` | Terraform: modules/databricks/security |
| `databricks_mws_permission_assignment` | Terraform: modules/databricks/metastore-assignment |
| `databricks_obo_token` | not used: long-lived secrets in state; DandaOps uses OIDC workload identity only |
| `databricks_permission_assignment` | Terraform: modules/databricks/workspace-access |
| `databricks_permissions` | Terraform: modules/databricks/compute, modules/databricks/security |
| `databricks_secret` | not used: secret values must not be in code or state; Key Vault-backed scopes (Azure) or values set outside Terraform |
| `databricks_secret_acl` | Terraform: modules/databricks/security |
| `databricks_secret_scope` | Terraform: modules/databricks/security |
| `databricks_service_principal` | Terraform: bootstrap: modules/databricks/service-principal, modules/databricks/identity |
| `databricks_service_principal_role` | Terraform: bootstrap: modules/databricks/service-principal |
| `databricks_service_principal_secret` | not used: long-lived secrets in state; DandaOps uses OIDC workload identity only |
| `databricks_sql_permissions` | not used: legacy table ACLs (Unity Catalog grants are used) |
| `databricks_token` | not used: long-lived secrets in state; DandaOps uses OIDC workload identity only |
| `databricks_user` | not used: users come from the identity provider (SCIM / automatic identity management) |
| `databricks_user_instance_profile` | not used: AWS instance profiles are legacy data access; Unity Catalog storage credentials are used |
| `databricks_user_role` | not used: AWS instance profiles are legacy data access; Unity Catalog storage credentials are used |

## Serving

| Resource | Coverage |
|---|---|
| `databricks_model_serving` | bundles: `model_serving_endpoints` |
| `databricks_model_serving_provisioned_throughput` | not used: Public Preview; provisioned throughput endpoints belong to products (model_serving_endpoints) |

## Settings

| Resource | Coverage |
|---|---|
| `databricks_account_network_policy` | Terraform: modules/databricks/account-settings |
| `databricks_account_setting_user_preference_v2` | not used: Beta, not part of the platform baseline |
| `databricks_account_setting_v2` | Terraform: modules/databricks/account-settings |
| `databricks_aibi_dashboard_embedding_access_policy_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_aibi_dashboard_embedding_approved_domains_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_automatic_cluster_update_workspace_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_compliance_security_profile_workspace_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_default_namespace_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_disable_legacy_access_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_disable_legacy_dbfs_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_disable_legacy_features_setting` | Terraform: modules/databricks/account-settings |
| `databricks_enhanced_security_monitoring_workspace_setting` | Terraform: modules/databricks/workspace-settings |
| `databricks_restrict_workspace_admins_setting` | Terraform: modules/databricks/metastore-assignment |
| `databricks_workspace_network_option` | Terraform: modules/databricks/serverless-network |
| `databricks_workspace_setting_v2` | Terraform: modules/databricks/workspace-settings |

## Storage

| Resource | Coverage |
|---|---|
| `databricks_dbfs_file` | not used: DBFS and mounts are deprecated (Unity Catalog volumes) |
| `databricks_file` | bundles: `jobs / bundle artifacts (files in the landing volume)` |
| `databricks_mount` | not used: DBFS and mounts are deprecated (Unity Catalog volumes) |

## Tags

| Resource | Coverage |
|---|---|
| `databricks_tag_policy` | Terraform: modules/databricks/governance |
| `databricks_workspace_entity_tag_assignment` | not used: tags on workspace objects owned by products |

## Unity Catalog

| Resource | Coverage |
|---|---|
| `databricks_ai_gateway_mcp_service` | bundles: `mcp_services` |
| `databricks_ai_gateway_model_provider_service` | bundles: `model_provider_services` |
| `databricks_ai_gateway_model_service` | bundles: `model_services` |
| `databricks_artifact_allowlist` | Terraform: modules/databricks/governance |
| `databricks_catalog` | Terraform: modules/databricks/federation, modules/databricks/received-shares, modules/databricks/unity-catalog |
| `databricks_catalog_workspace_binding` | not used: deprecated (databricks_workspace_binding is used) |
| `databricks_connection` | Terraform: modules/databricks/federation |
| `databricks_credential` | Terraform: modules/databricks/service-credentials |
| `databricks_entity_tag_assignment` | Terraform: modules/databricks/uc-governance |
| `databricks_external_location` | Terraform: modules/databricks/unity-catalog, stages/4-workspace/aws |
| `databricks_external_metadata` | not used: Public Preview; lineage entries for external systems are maintained by data teams |
| `databricks_grant` | Terraform: modules/databricks/federation, modules/databricks/governance, modules/databricks/metastore-assignment |
| `databricks_grants` | Terraform: modules/databricks/workspace-catalog |
| `databricks_metastore` | Terraform: modules/databricks/metastore |
| `databricks_metastore_assignment` | Terraform: modules/databricks/metastore-assignment |
| `databricks_metastore_data_access` | not used: metastore-level root credential is legacy; catalogs use their own storage |
| `databricks_online_table` | not used: deprecated (synced tables in Lakebase) |
| `databricks_policy_info` | Terraform: modules/databricks/uc-governance |
| `databricks_registered_model` | bundles: `registered_models` |
| `databricks_rfa_access_request_destinations` | Terraform: modules/databricks/uc-governance |
| `databricks_schema` | Terraform: modules/databricks/unity-catalog |
| `databricks_secret_uc` | not used: the secret value is not write-only and would be stored in state; create UC secrets outside Terraform |
| `databricks_sql_table` | bundles: `pipelines / jobs (tables are created by workloads)` |
| `databricks_storage_credential` | Terraform: modules/databricks/unity-catalog |
| `databricks_system_schema` | Terraform: modules/databricks/governance |
| `databricks_volume` | Terraform: modules/databricks/unity-catalog |
| `databricks_workspace_binding` | Terraform: modules/databricks/unity-catalog |

## Workspace

| Resource | Coverage |
|---|---|
| `databricks_dashboard` | bundles: `dashboards` |
| `databricks_directory` | not used: folders are created by bundle deployments |
| `databricks_git_credential` | not used: long-lived secrets in state; DandaOps uses OIDC workload identity only |
| `databricks_global_init_script` | not used: legacy; cluster-scoped init scripts from volumes + artifact allowlist instead |
| `databricks_notebook` | bundles: `bundle sync (notebooks)` |
| `databricks_notification_destination` | Terraform: modules/databricks/notifications |
| `databricks_repo` | not used: Git folders are developer workspace objects; CI deploys bundles instead |
| `databricks_workspace_conf` | Terraform: modules/databricks/security |
| `databricks_workspace_file` | bundles: `bundle sync (files)` |
