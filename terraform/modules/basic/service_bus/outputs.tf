output "name" {
  value = azurerm_servicebus_namespace.service_bus.name
}

output "namespace_id" {
  value = azurerm_servicebus_namespace.service_bus.id
}

output "endpoint" {
  value = azurerm_servicebus_namespace.service_bus.endpoint
}
output "id" {
  description = "Namespace resource ID (same as namespace_id)."
  value       = azurerm_servicebus_namespace.service_bus.id
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity, if enabled."
  value       = try(azurerm_servicebus_namespace.service_bus.identity[0].principal_id, null)
}

output "security" {
  description = "Security settings as deployed, for tests and reviews: local (SAS) auth, public network access, minimum TLS."
  value = {
    local_auth_enabled            = azurerm_servicebus_namespace.service_bus.local_auth_enabled
    public_network_access_enabled = azurerm_servicebus_namespace.service_bus.public_network_access_enabled
    minimum_tls_version           = azurerm_servicebus_namespace.service_bus.minimum_tls_version
  }
}
