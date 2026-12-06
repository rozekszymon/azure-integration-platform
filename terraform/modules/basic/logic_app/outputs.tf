output "principal_id" {
  description = "Principal ID of the system-assigned identity, or null."
  value       = var.use_managed_identity && length(var.user_assigned_identity_ids) == 0 ? azurerm_logic_app_workflow.workflow.identity[0].principal_id : null
}

output "name" {
  value = azurerm_logic_app_workflow.workflow.name
}

# Deprecated: misspelled, use "endpoint".
output "enpoint" {
  value = azurerm_logic_app_workflow.workflow.access_endpoint
}

output "endpoint" {
  value = azurerm_logic_app_workflow.workflow.access_endpoint
}
output "id" {
  value = azurerm_logic_app_workflow.workflow.id
}