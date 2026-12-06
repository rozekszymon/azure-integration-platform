data "azurerm_key_vault_secret" "secret" {
  name         = var.secret_name
  key_vault_id = var.key_vault_id
}
