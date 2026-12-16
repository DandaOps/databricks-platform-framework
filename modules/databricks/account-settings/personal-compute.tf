# Personal Compute policy (account setting). ON = every user in every workspace may use it
# (Databricks default); DELEGATE = workspace admins grant it per workspace. null = unchanged.
resource "databricks_account_setting_v2" "personal_compute" {
  count = var.personal_compute == null ? 0 : 1
  name  = "personal_compute"
  personal_compute = {
    value = var.personal_compute
  }
}
