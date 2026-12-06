output "id" {
  value = azurerm_api_management_subscription.subscription.id
}

output "primary_key" {
  value     = azurerm_api_management_subscription.subscription.primary_key
  sensitive = true
}

output "key_vault_secret_versionless_id" {
  value = var.key_vault_secret == null ? null : azurerm_key_vault_secret.primary_key[0].versionless_id
}
