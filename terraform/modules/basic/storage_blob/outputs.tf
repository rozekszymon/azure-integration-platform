output "id" {
  value = azurerm_storage_blob.storage_blob.id
}

output "url" {
  description = "Blob URL without a SAS token."
  value       = azurerm_storage_blob.storage_blob.url
}

output "storage_blob_url" {
  description = "Blob URL with a read-only SAS token."
  value       = "${azurerm_storage_blob.storage_blob.url}${data.azurerm_storage_account_sas.sas_token.sas}"
  sensitive   = true
}
