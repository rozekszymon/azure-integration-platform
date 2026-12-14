output "versionless_ids" {
  description = "Map of secret name to versionless secret ID, e.g. for @Microsoft.KeyVault(SecretUri=...) references. There is no output with the values."
  value       = { for secret in values(azurerm_key_vault_secret.secret) : secret.name => secret.versionless_id }
}
