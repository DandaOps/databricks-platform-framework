terraform {
  # Partial configuration: CI passes storage_account_name, container_name=account, key=3-registration/<env>.tfstate.
  backend "azurerm" {
    use_azuread_auth = true
    use_oidc         = true
  }
}
