output "name" {
  value = azurerm_api_management.api_management.name
}

output "id" {
  value = azurerm_api_management.api_management.id
}

output "principal_id" {
  value = azurerm_api_management.api_management.identity[0].principal_id
}

output "logger_id" {
  value = var.api_management_logger_settings != null ? azurerm_api_management_logger.apim_logger[0].id : null
}

output "developer_portal_url" {
  value = azurerm_api_management.api_management.developer_portal_url
}

output "public_ip_addresses" {
  value = azurerm_api_management.api_management.public_ip_addresses
}

output "gateway_url" {
  value = azurerm_api_management.api_management.gateway_url
}

output "application_client_id" {
  description = "Client ID of the developer portal sign-in app registration, or null when developer_portal_sign_in is off."
  value       = !var.developer_portal_sign_in ? null : azuread_application.developer_portal[0].client_id
}

output "security" {
  description = "Security posture, asserted by the tests."
  value = {
    developer_portal_sign_in = var.developer_portal_sign_in
    min_api_version          = var.min_api_version
    logger_entra_auth        = var.api_management_logger_settings == null ? null : var.api_management_logger_settings.identity_client_id != null
  }
}
