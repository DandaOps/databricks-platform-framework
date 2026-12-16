data "terraform_remote_state" "account" { # 1-account outputs
  backend = "azurerm"
  config = {
    storage_account_name = local.account.state_storage_account
    container_name       = "account"
    key                  = "1-account.tfstate"
    use_azuread_auth     = true
    use_oidc             = true
  }
}

data "terraform_remote_state" "cloud" { # 2-cloud outputs of this environment
  backend = "azurerm"
  config = {
    storage_account_name = local.account.state_storage_account
    container_name       = var.environment
    key                  = "2-cloud.tfstate"
    use_azuread_auth     = true
    use_oidc             = true
  }
}
