output "name" {
  value = azurerm_storage_account.storage_account.name
}

output "id" {
  value = azurerm_storage_account.storage_account.id
}

output "primary_blob_endpoint" {
  value = azurerm_storage_account.storage_account.primary_blob_endpoint
}

output "primary_table_endpoint" {
  value = azurerm_storage_account.storage_account.primary_table_endpoint
}

output "primary_access_key" {
  description = "Only for the Azure Files content share of Consumption (Y1) and Elastic Premium Function Apps, which cannot use an identity there. Null while shared_access_key_enabled is false. Never hand it to application code."
  value       = var.shared_access_key_enabled ? azurerm_storage_account.storage_account.primary_access_key : null
  sensitive   = true
}

output "primary_web_endpoint" {
  value = azurerm_storage_account.storage_account.primary_web_endpoint
}
