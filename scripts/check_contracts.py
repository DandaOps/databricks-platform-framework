#!/usr/bin/env python3
"""Static contract checks between stages, the CI workflows and the deployments YAML.

Usage: python scripts/check_contracts.py [CONFIG_DIR ...]
Without arguments the examples/<cloud> directories are checked.
Standard library only.
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLOUDS = ("azure", "aws")
STAGES = ("1-account", "2-cloud", "3-registration", "4-workspace")
# Stage that owns each environment YAML file (must match the detect step of platform.yml)
STAGE4_FILES = {"unity-catalog", "compute", "security"}
REMOTE_STAGE = {"account": "1-account", "cloud": "2-cloud", "registration": "3-registration",
                # Disaster recovery: the secondary environment reads its primary environment (same stage allowed).
                "dr_primary_cloud": "2-cloud", "dr_primary_registration": "3-registration"}
# Allowed state locations: (container or key prefix, key)
STATE_KEYS = {
    "1-account": ("account", "1-account.tfstate"),
    "2-cloud": ("<env>", "2-cloud.tfstate"),
    "3-registration": ("account", "3-registration/<env>.tfstate"),
    "4-workspace": ("<env>", "4-workspace.tfstate"),
}

checks = broken = 0


def check(ok, msg):
    global checks, broken
    checks += 1
    if not ok:
        broken += 1
        print("FAIL", msg)


def tf_text(path):
    return "".join(open(f).read() for f in sorted(glob.glob(os.path.join(path, "*.tf"))))


def outputs(path):
    return set(re.findall(r'^output\s+"(\w+)"', tf_text(path), re.M))


def stage_dir(stage, cloud):
    return os.path.join(ROOT, "stages", stage, cloud)


# 1. Remote-state wiring: every output a stage consumes exists upstream.
for cloud in CLOUDS:
    for stage in STAGES:
        d = stage_dir(stage, cloud)
        t = tf_text(d)
        alias = dict(re.findall(r'(\w+)\s*=\s*data\.terraform_remote_state\.(\w+)\.outputs\s*$', t, re.M))
        used = set(re.findall(r'data\.terraform_remote_state\.(\w+)\.outputs\.(\w+)', t))
        for local_name, rs in alias.items():
            used |= {(rs, o) for o in re.findall(rf'local\.{local_name}\.(\w+)', t)}
        for rs, out in sorted(used):
            up = REMOTE_STAGE.get(rs)
            check(up is not None, f"{stage}/{cloud}: unknown remote state '{rs}'")
            if up:
                check(STAGES.index(up) < STAGES.index(stage) or (rs.startswith("dr_primary_") and up == stage), f"{stage}/{cloud}: reads later stage {up}")
                check(out in outputs(stage_dir(up, cloud)), f"{stage}/{cloud}: '{out}' is not an output of {up}/{cloud}")

        # 2. Remote-state locations follow the state key contract.
        for rs, body in re.findall(r'data\s+"terraform_remote_state"\s+"(\w+)"\s*\{(.*?)\n\}', t, re.S):
            want_container, want_key = STATE_KEYS[REMOTE_STAGE[rs]]
            key = re.search(r'key\s*=\s*"([^"]+)"', body).group(1).replace("${var.environment}", "<env>").replace("${local.dr.primary}", "<env>")
            if cloud == "azure":
                c = re.search(r'container_name\s*=\s*("([^"]+)"|var\.environment|local\.dr\.primary)', body).group(1)
                c = "<env>" if c in ("var.environment", "local.dr.primary") else c.strip('"')
                check((c, key) == (want_container, want_key), f"{stage}/{cloud}: remote state {rs} at {c}/{key}")
            else:
                check(key == f"{want_container}/{want_key}", f"{stage}/{cloud}: remote state {rs} at {key}")

        # 3. Backend is a partial configuration (CI passes the location).
        b = open(os.path.join(d, "backend.tf")).read()
        check(not re.search(r'^\s*(key|bucket|container_name|storage_account_name)\s*=', b, re.M),
              f"{stage}/{cloud}: backend.tf must be partial")
        check(not os.path.exists(os.path.join(d, "main.tf")), f"{stage}/{cloud}: main.tf is not used")
        check(os.path.exists(os.path.join(d, ".terraform.lock.hcl")), f"{stage}/{cloud}: missing lock file")

        # 4. Stage ↔ YAML ownership (CI detect maps unity-catalog/compute/security → stage 4).
        for f in re.findall(r'env_dir\}/([\w-]+)\.yaml', t):
            owner = "4-workspace" if f in STAGE4_FILES else "2-cloud"
            check(STAGES.index(stage) >= STAGES.index(owner), f"{stage}/{cloud}: reads {f}.yaml owned by {owner}")
        if stage == "1-account":
            check("env_dir" not in t, "1-account must not read environment YAML")

# 5. Naming contracts other repositories rely on.
src = {p: open(p).read() for p in glob.glob(os.path.join(ROOT, "**", "*.tf"), recursive=True) if "/.terraform/" not in p}
alltf = "".join(src.values())


def mod(path):
    return tf_text(os.path.join(ROOT, "modules", path))


check('"deployer-${' in mod("databricks/identity"), "identity: deployer-<id> lookup")
check('"bundles-${' in mod("databricks/identity"), "identity: bundles-<product>-<env> lookup")
uc = mod("databricks/unity-catalog")
check('"${var.environment}_${' in uc, "unity-catalog: catalog <env>_<product>")
check(uc.count('"ISOLATED"') >= 1 and "ISOLATION_MODE_ISOLATED" in uc, "unity-catalog: isolated catalog + credential")
check('"landing"' in uc and '"files"' in uc and '"EXTERNAL"' in uc, "unity-catalog: schema landing + EXTERNAL volume files")
check("landing/${" in uc, "unity-catalog: volume at <lake>/landing/<product>/")
comp = mod("databricks/compute")
check('"bundles-${' in comp and '"CAN_USE"' in comp, "compute: policy bundles-<product> + CAN_USE")
# databricks_grants is authoritative: only allowed on the auto-created workspace catalog (workspace-local, lockdown).
GRANTS_OK = {os.path.join(ROOT, "modules", "databricks", "workspace-catalog", "workspace-catalog.tf")}
check(not any(re.search(r'resource\s+"databricks_grants"', t) for p, t in src.items() if p not in GRANTS_OK),
      "never databricks_grants outside modules/databricks/workspace-catalog (use databricks_grant)")
wa = mod("databricks/workspace-access")
check("group_name" in wa and "service_principal_name" in wa, "workspace-access: group_name / service_principal_name")
check('"interactive-${' in comp, "compute: optional policy interactive-<product>")
check('"bundles-${' in mod("databricks/cost"), "cost: usage policy bundles-<product>-<env>")
check("databricks_e2_account_id" in tf_text(stage_dir("2-cloud", "aws")), "2-cloud/aws: root bucket policy has the DatabricksAccountId condition")

# 6. Deployments YAML: every file a stage reads exists in every environment.
dirs = sys.argv[1:] or [os.path.join(ROOT, "examples", c) for c in CLOUDS]
for cfg in dirs:
    acct = open(os.path.join(cfg, "account", "account.yaml")).read()
    cloud = re.search(r'^cloud:\s*(\w+)', acct, re.M).group(1)
    # cicd.yaml lives at the repository root (a cloud variant folder shares it)
    root = os.path.abspath(cfg)
    while not os.path.exists(os.path.join(root, "cicd.yaml")) and os.path.dirname(root) != root:
        root = os.path.dirname(root)
    check(os.path.exists(os.path.join(root, "cicd.yaml")), f"{cfg}: cicd.yaml")
    envs = sorted(os.listdir(os.path.join(cfg, "environments")))
    # The CI job chain (<env>-2/-3/-4 jobs and detect ENVS) must list exactly these environments, e.g. after
    # adding a disaster recovery secondary. Framework examples have no workflow: the templates' chain applies.
    wf = os.path.join(root, ".github", "workflows", "platform.yml")
    if os.path.exists(wf):
        w = open(wf).read()
        chain = sorted({m for m in re.findall(r'^  ([a-z][a-z0-9-]*)-2:\s*$', w, re.M)})
        detect = sorted(re.search(r'ENVS:\s*([a-z0-9 -]+?)\s*(#|$)', w, re.M).group(1).split())
        check(chain == envs and detect == envs, f"{cfg}: environments {envs}, CI jobs {chain}, detect ENVS {detect} must match")
        for e in envs:
            check(all(re.search(rf'^  {re.escape(e)}-{n}:\s*$', w, re.M) for n in (2, 3, 4)), f"{cfg}: CI jobs {e}-2, {e}-3, {e}-4")
    else:
        check(envs == ["dev", "prod", "test"], f"{cfg}: environments {envs} must match the templates' CI job chain")
    for stage in STAGES:
        t = tf_text(stage_dir(stage, cloud))
        for f in re.findall(r'config_dir\}/account/([\w-]+)\.yaml', t):
            check(os.path.exists(os.path.join(cfg, "account", f + ".yaml")), f"{cfg}: account/{f}.yaml ({stage})")
        for e in envs:
            for f in re.findall(r'env_dir\}/([\w-]+)\.yaml', t):
                check(os.path.exists(os.path.join(cfg, "environments", e, f + ".yaml")),
                      f"{cfg}: environments/{e}/{f}.yaml ({stage})")

print(f"{checks} contract checks, {broken} broken")
sys.exit(1 if broken else 0)
