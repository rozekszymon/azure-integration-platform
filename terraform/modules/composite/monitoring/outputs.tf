output "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics workspace. Pass this to the log_analytics_workspace_id inputs of other modules."
  value       = module.log_analytics_workspace.id
}

output "log_analytics_workspace_name" {
  value = module.log_analytics_workspace.name
}

output "log_analytics_workspace_customer_id" {
  description = "Workspace (customer) GUID, used by agents and queries."
  value       = module.log_analytics_workspace.workspace_id
}

output "application_insights_id" {
  value = module.application_insights.id
}

output "application_insights_connection_string" {
  value     = module.application_insights.connection_string
  sensitive = true
}

output "application_insights_instrumentation_key" {
  value     = module.application_insights.instrumentation_key
  sensitive = true
}
