# AI/BI dashboard embedding (null = unchanged; Databricks default ALLOW_APPROVED_DOMAINS).
resource "databricks_aibi_dashboard_embedding_access_policy_setting" "this" {
  count = var.aibi_embedding_policy == null ? 0 : 1
  aibi_dashboard_embedding_access_policy {
    access_policy_type = var.aibi_embedding_policy
  }
}

# Applies only while the policy is ALLOW_APPROVED_DOMAINS.
resource "databricks_aibi_dashboard_embedding_approved_domains_setting" "this" {
  count = length(var.aibi_approved_domains) > 0 ? 1 : 0
  aibi_dashboard_embedding_approved_domains {
    approved_domains = var.aibi_approved_domains
  }
  depends_on = [databricks_aibi_dashboard_embedding_access_policy_setting.this]
}
