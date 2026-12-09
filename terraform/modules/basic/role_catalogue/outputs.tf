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
