output "key_vault_secret_value" {
  description = "The secret value."
  value       = data.azurerm_key_vault_secret.secret.value
  sensitive   = true
}

output "versionless_id" {
  description = "Versionless ID of the secret, useful for Key Vault references in app settings."
  value       = data.azurerm_key_vault_secret.secret.versionless_id
}
