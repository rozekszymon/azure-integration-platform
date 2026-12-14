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
