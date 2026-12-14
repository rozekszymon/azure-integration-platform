output "versionless_id" {
  description = "Versionless ID of the secret, for @Microsoft.KeyVault(SecretUri=...) references in app settings or APIM named values."
  value       = "${data.azurerm_key_vault.vault.vault_uri}secrets/${var.secret_name}"
}

output "app_setting_reference" {
  description = "Ready-made app setting value: @Microsoft.KeyVault(SecretUri=<versionless id>)."
  value       = "@Microsoft.KeyVault(SecretUri=${data.azurerm_key_vault.vault.vault_uri}secrets/${var.secret_name})"
}
