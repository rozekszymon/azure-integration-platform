output "role_assignment_ids" {
  description = "Map of list index to role assignment ID."
  value       = { for key, assignment in azurerm_role_assignment.role_assignment : key => assignment.id }
}
