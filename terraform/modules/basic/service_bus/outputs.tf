output "name" {
  value = azurerm_servicebus_namespace.service_bus.name
}

output "namespace_id" {
  value = azurerm_servicebus_namespace.service_bus.id
}

output "primary_access_key" {
  value     = azurerm_servicebus_namespace.service_bus.default_primary_key
  sensitive = true
}

output "primary_access_connection_string" {
  value     = azurerm_servicebus_namespace.service_bus.default_primary_connection_string
  sensitive = true
}

output "endpoint" {
  value = azurerm_servicebus_namespace.service_bus.endpoint
}
output "id" {
  description = "Namespace resource ID (same as namespace_id)."
  value       = azurerm_servicebus_namespace.service_bus.id
}

output "authorization_rule_primary_connection_string" {
  value     = var.authorization_rule == null ? null : azurerm_servicebus_namespace_authorization_rule.authorization_rule[0].primary_connection_string
  sensitive = true
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity, if enabled."
  value       = try(azurerm_servicebus_namespace.service_bus.identity[0].principal_id, null)
}
