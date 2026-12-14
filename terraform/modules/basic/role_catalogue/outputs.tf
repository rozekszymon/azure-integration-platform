locals {
  service_bus_namespace = "(?i)^/subscriptions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/resourceGroups/[^/]+/providers/Microsoft[.]ServiceBus/namespaces/[a-z0-9-]+"
  service_bus_entity    = "[a-z0-9_~.-]+"
}

output "service_bus_scope_patterns" {
  description = "Full ARM resource ID patterns for Service Bus role assignments."
  value = {
    servicebus_topic        = "${local.service_bus_namespace}/topics/${local.service_bus_entity}$"
    servicebus_subscription = "${local.service_bus_namespace}/topics/${local.service_bus_entity}/subscriptions/${local.service_bus_entity}$"
    servicebus_queue        = "${local.service_bus_namespace}/queues/${local.service_bus_entity}$"
  }
}

output "roles" {
  description = "Assignable roles: name => { id, used_for }. The id is the built-in role definition GUID."
  value       = local.catalogue.roles
}

output "role_names" {
  description = "Names of the assignable roles."
  value       = keys(local.catalogue.roles)
}

output "role_ids" {
  description = "Role definition GUIDs of the assignable roles."
  value       = [for role in values(local.catalogue.roles) : role.id]
}

output "principal_types" {
  description = "Principal types that may receive a role: Group and ServicePrincipal, never User."
  value       = local.catalogue.principal_types
}

output "connections" {
  description = "Declared connections: target kind => what the identity may do => roles it takes (all from the catalogue)."
  value       = local.catalogue.connections
}

output "vending_role_names" {
  description = "Roles the resource group vending pipeline may assign on a resource group (Contributor, Reader)."
  value       = keys(local.catalogue.vending_roles)
}
