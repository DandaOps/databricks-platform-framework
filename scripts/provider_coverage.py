"""Databricks provider coverage: every resource of the pinned provider -> where DandaOps covers it.

Every resource in the provider documentation is either managed by Terraform here or in the bootstrap
framework, deployed by the product bundles, or listed in EXCLUDED with the reason. Writes
docs/provider-coverage.md; --check fails on an unclassified resource or a stale document.

Usage (from the repository root, sibling repositories next to it):
  git clone --depth 1 --branch v<version> https://github.com/databricks/terraform-provider-databricks /tmp/tpd
  python3 scripts/provider_coverage.py --docs /tmp/tpd/docs [--check]
The provider version is read from stages/1-account/azure/.terraform.lock.hcl.
"""
import argparse, collections, glob, pathlib, re, sys

FRAMEWORK = pathlib.Path(__file__).resolve().parent.parent
OUT = FRAMEWORK / "docs/provider-coverage.md"

# DAB: Terraform resource → bundle resource type used by the asset-bundles template
DAB = {
    "databricks_job": "jobs", "databricks_pipeline": "pipelines", "databricks_cluster": "jobs (job clusters) / clusters",
    "databricks_library": "jobs (task libraries)", "databricks_app": "apps", "databricks_alert": "alerts",
    "databricks_alert_v2": "alerts", "databricks_dashboard": "dashboards", "databricks_mlflow_experiment": "experiments",
    "databricks_registered_model": "registered_models", "databricks_model_serving": "model_serving_endpoints",
    "databricks_quality_monitor": "quality_monitors", "databricks_vector_search_endpoint": "vector_search_endpoints",
    "databricks_vector_search_index": "vector_search_indexes", "databricks_postgres_project": "postgres_projects",
    "databricks_postgres_branch": "postgres_branches", "databricks_postgres_endpoint": "postgres_endpoints",
    "databricks_postgres_database": "postgres_databases", "databricks_postgres_role": "postgres_roles",
"databricks_postgres_synced_table": "postgres_synced_tables",
    "databricks_postgres_snapshot_schedule": "postgres_snapshot_schedules", "databricks_feature_engineering_feature": "features",
    "databricks_ai_gateway_model_service": "model_services", "databricks_ai_gateway_mcp_service": "mcp_services",
    "databricks_ai_gateway_model_provider_service": "model_provider_services",
    "databricks_notebook": "bundle sync (notebooks)", "databricks_workspace_file": "bundle sync (files)",
    "databricks_query": "dashboards / jobs (SQL tasks)", "databricks_sql_table": "pipelines / jobs (tables are created by workloads)",
    "databricks_file": "jobs / bundle artifacts (files in the landing volume)",
}
# Not used, with the reason (kept short; the docs page explains the product)
EXCLUDED = {}
def ex(names, reason):
    for n in names.split():
        EXCLUDED["databricks_" + n] = reason
ex("sql_alert sql_dashboard sql_query sql_visualization sql_widget", "deprecated legacy Databricks SQL objects (use alerts, dashboards)")
ex("lakehouse_monitor quality_monitor_v2", "deprecated (quality_monitor / data_quality_monitor)")
ex("catalog_workspace_binding", "deprecated (databricks_workspace_binding is used)")
ex("dbfs_file mount", "DBFS and mounts are deprecated (Unity Catalog volumes)")
ex("group_instance_profile user_instance_profile group_role user_role instance_profile", "AWS instance profiles are legacy data access; Unity Catalog storage credentials are used")
ex("sql_permissions", "legacy table ACLs (Unity Catalog grants are used)")
ex("mlflow_model mlflow_webhook", "workspace model registry is legacy (models in Unity Catalog)")
ex("metastore_data_access", "metastore-level root credential is legacy; catalogs use their own storage")
ex("online_table", "deprecated (synced tables in Lakebase)")
ex("token obo_token service_principal_secret git_credential", "long-lived secrets in state; DandaOps uses OIDC workload identity only")
ex("secret", "secret values must not be in code or state; Key Vault-backed scopes (Azure) or values set outside Terraform")
ex("user", "users come from the identity provider (SCIM / automatic identity management)")
ex("account_iam_group_v2 account_iam_service_principal_v2 account_iam_user_v2 account_iam_direct_group_member_v2 account_iam_workspace_assignment_v2 workspace_iam_group_v2 workspace_iam_service_principal_v2 workspace_iam_user_v2 workspace_iam_direct_group_member_v2 workspace_iam_workspace_assignment_v2",
   "v2 duplicate of a v1 identity resource already used (group, service principal, member, assignment)")
ex("workspace_iam_workspace_identity_detail_v2", "import-only singleton to deactivate a principal; an operational action, not configuration")
ex("genie_agent apps_settings_custom_template database_database_catalog database_synced_database_table materialized_features_feature_tag online_store postgres_data_api private_network_gateway",
   "Private Preview (needs enablement by Databricks)")
ex("agent_kit_managed_memory_entry agent_kit_managed_memory_store agent_kit_session agent_kit_session_store knowledge_assistant knowledge_assistant_knowledge_source supervisor_agent supervisor_agent_tool",
   "Agent Bricks (Beta): product-level agents, not platform configuration")
ex("lakewatch_alert_config lakewatch_common_config lakewatch_datasource lakewatch_datasource_config lakewatch_parser lakewatch_parser_version lakewatch_rule lakewatch_rule_config",
   "Lakewatch (Beta): security analytics product, configured by the security team")
ex("app_space sandbox account_setting_user_preference_v2 postgres_cdf_config", "Beta, not part of the platform baseline")
ex("database_instance", "Database Instances (Public Preview) are superseded by Lakebase Postgres (postgres_* in bundles)")
ex("model_serving_provisioned_throughput", "Public Preview; provisioned throughput endpoints belong to products (model_serving_endpoints)")
ex("warehouses_default_warehouse_override", "per-user preference (Beta)")
ex("workspace_entity_tag_assignment", "tags on workspace objects owned by products")
ex("directory", "folders are created by bundle deployments")
ex("global_init_script", "legacy; cluster-scoped init scripts from volumes + artifact allowlist instead")
ex("provider", "token providers only (bearer token in state); Databricks-to-Databricks providers are created automatically and mounted via unity-catalog.yaml received_shares")
ex("secret_uc", "the secret value is not write-only and would be stored in state; create UC secrets outside Terraform")
ex("postgres_catalog", "it creates a Unity Catalog catalog, which products may not do (name contract); synced tables go into the product catalog instead")
ex("data_quality_refresh", "starts a monitor refresh run: an operation, not configuration")
ex("external_metadata", "Public Preview; lineage entries for external systems are maintained by data teams")
ex("repo", "Git folders are developer workspace objects; CI deploys bundles instead")
ex("ai_search_endpoint ai_search_index", "bundles still use vector_search_endpoints / vector_search_indexes (same service)")


def provider_version():
    lock = (FRAMEWORK / "stages/1-account/azure/.terraform.lock.hcl").read_text()
    return re.search(r'provider "registry.terraform.io/databricks/databricks" \{\s*version\s*=\s*"([^"]+)"', lock).group(1)


def inventory(docs):
    inv = collections.defaultdict(list)
    for f in sorted(pathlib.Path(docs, "resources").glob("*.md")):
        text = f.read_text()
        name = re.search(r"^# (databricks_\w+) \(?resource\)?", text, re.M | re.I)
        sub = re.search(r'^subcategory:\s*"([^"]*)"', text, re.M)
        if name:
            inv[sub.group(1) if sub else "Other"].append(name.group(1))
    return inv


def used_in_terraform(root):
    found = collections.defaultdict(set)
    for repo, label in (("databricks-platform-framework", ""), ("databricks-bootstrap-framework", "bootstrap: ")):
        base = root / repo
        for f in glob.glob(str(base / "**/*.tf"), recursive=True):
            if "/.terraform/" in f or "/tests/" in f:
                continue
            for n in re.findall(r'resource\s+"(databricks_\w+)"', open(f).read()):
                found[n].add(label + str(pathlib.Path(f).parent.relative_to(base)))
    return found


def dab_types(root):
    t = ""
    for f in glob.glob(str(root / "databricks-asset-bundles-framework/**/*"), recursive=True):
        if f.endswith((".yml", ".yaml", ".tmpl")) and "/.terraform/" not in f:
            try:
                t += open(f).read()
            except (UnicodeDecodeError, IsADirectoryError):
                pass
    return set(re.findall(r"^\s+([a-z_]+):\s*$", t, re.M))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--docs", required=True, help="docs/ of terraform-provider-databricks at the pinned version")
    ap.add_argument("--repos", default=str(FRAMEWORK.parent), help="directory with the DandaOps framework repositories")
    ap.add_argument("--check", action="store_true", help="fail if unclassified or docs/provider-coverage.md is stale")
    a = ap.parse_args()
    root = pathlib.Path(a.repos)
    if not (root / "databricks-bootstrap-framework").is_dir() or not (root / "databricks-asset-bundles-framework").is_dir():
        sys.exit(f"{root}: databricks-bootstrap-framework and databricks-asset-bundles-framework must be checked out here")
    inv, tf, dab = inventory(a.docs), used_in_terraform(root), dab_types(root)
    if not inv:
        sys.exit(f"{a.docs}: no resources found (expected docs/resources/*.md)")
    rows, missing, counts = [], [], collections.Counter()
    for sub in sorted(inv):
        for n in sorted(inv[sub]):
            if n in tf:
                where, kind = "Terraform: " + ", ".join(sorted(tf[n])[:3]), "terraform"
            elif n in DAB and DAB[n].split()[0] in dab | {"bundle", "jobs", "dashboards", "pipelines"}:
                where, kind = "bundles: `" + DAB[n] + "`", "dab"
            elif n in EXCLUDED:
                where, kind = "not used: " + EXCLUDED[n], "excluded"
            else:
                where, kind = "**UNCLASSIFIED**", "missing"
                missing.append(n)
            counts[kind] += 1
            rows.append((sub, n, where))
    lines = ["# Databricks provider coverage", "",
             f"Every resource of the pinned `databricks/databricks` provider ({provider_version()}), grouped like the",
             "[provider documentation](https://registry.terraform.io/providers/databricks/databricks/latest/docs), and where",
             "DandaOps covers it: the platform (Terraform), the product bundles (Declarative Automation Bundles), or not used",
             "with the reason. Regenerate with `scripts/provider_coverage.py` after every provider upgrade; a resource",
             "that is not classified fails the check.", "",
             f"Terraform: {counts['terraform']} · bundles: {counts['dab']} · not used: {counts['excluded']} · total: {sum(counts.values())}", ""]
    cur = None
    for sub, n, where in rows:
        if sub != cur:
            lines += ["", f"## {sub}", "", "| Resource | Coverage |", "|---|---|"]
            cur = sub
        lines.append(f"| `{n}` | {where} |")
    text = "\n".join(lines) + "\n"
    stale = not OUT.exists() or OUT.read_text() != text
    if a.check:
        if stale:
            print("docs/provider-coverage.md is stale: run scripts/provider_coverage.py --docs ... and commit it")
    else:
        OUT.parent.mkdir(exist_ok=True)
        OUT.write_text(text)
        stale = False
    for n in missing:
        print("UNCLASSIFIED", n)
    print(f"provider coverage: terraform {counts['terraform']}, bundles {counts['dab']}, excluded {counts['excluded']}, unclassified {len(missing)}")
    sys.exit(1 if missing or stale else 0)


if __name__ == "__main__":
    main()
