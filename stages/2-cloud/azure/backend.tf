terraform {
  # Partial configuration: CI passes storage_account_name, container_name=<env>, key=2-cloud.tfstate.
  backend "azurerm" {
    use_azuread_auth = true
    use_oidc         = true
  }
}
