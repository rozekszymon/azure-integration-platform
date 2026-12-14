output "id" {
  value = azurerm_storage_blob.storage_blob.id
}

output "url" {
  description = "Blob URL. Readers get Storage Blob Data Reader (or a connection with kind storage_container) instead of a SAS token."
  value       = azurerm_storage_blob.storage_blob.url
}
