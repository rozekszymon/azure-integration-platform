output "storage_container_name" {
  value = azurerm_storage_container.storage_container.name
}

output "id" {
  value = azurerm_storage_container.storage_container.id
}

output "url" {
  description = "Data plane URL of the container."
  value       = azurerm_storage_container.storage_container.url
}
