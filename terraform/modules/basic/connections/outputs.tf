output "role_assignment_ids" {
  description = "Map of \"<connection name>/<role>\" to role assignment ID."
  value       = { for key, assignment in azurerm_role_assignment.connection : key => assignment.id }
}

output "roles" {
  description = "Map of connection name to the roles it was given."
  value       = { for name, connection in var.connections : name => module.role_catalogue.connections[connection.kind][connection.can] }
}

output "connections_map" {
  description = "The declared connections without principal IDs (name => to, kind, can), e.g. for a diagram or a review of who talks to what."
  value       = { for name, connection in var.connections : name => { to = connection.to, kind = connection.kind, can = connection.can } }
}
