output "resource_groups" {
  description = "Resource groups of this environment: name => project, owner, cost_center."
  value       = { for name, group in local.resource_groups : name => { project = group.project, owner = group.owner, cost_center = group.cost_center } }
}

output "role_assignments" {
  description = "Who got which role where, as \"<resource group>/<deployment|plan|developers>\" => role."
  value       = { for key, assignment in local.assignments : key => assignment.role }
}
