output "secrets" {
  description = "Map of secret name to its value and versionless ID."
  value = {
    for secret in values(azurerm_key_vault_secret.secret) :
    secret.name => {
      value         = secret.value
      versionlessid = secret.versionless_id
    }
  }
  sensitive = true
}

output "versionless_ids" {
  description = "Map of secret name to versionless secret ID (not sensitive), e.g. for @Microsoft.KeyVault(SecretUri=...) references."
  value       = { for secret in values(azurerm_key_vault_secret.secret) : secret.name => secret.versionless_id }
}
