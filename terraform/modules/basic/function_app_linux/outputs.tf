output "id" {
  value = azurerm_linux_function_app.function_app.id
}

output "name" {
  value = azurerm_linux_function_app.function_app.name
}

output "default_hostname" {
  value = azurerm_linux_function_app.function_app.default_hostname
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity, or null."
  value       = var.use_managed_identity ? azurerm_linux_function_app.function_app.identity[0].principal_id : null
}

output "outbound_ip_address_list" {
  value = azurerm_linux_function_app.function_app.outbound_ip_address_list
}
