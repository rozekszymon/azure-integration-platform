output "shared" {
  description = "Names of the shared platform resources."
  value       = local.shared
}

output "workload" {
  description = "Names of the workload resources (resource group, App Service plan)."
  value       = local.workload
}

output "application" {
  description = "Names of the application resources, or null when application is not set."
  value       = local.application
}

output "service_bus_fully_qualified_namespace" {
  description = "<namespace>.servicebus.windows.net of the shared Service Bus."
  value       = "${local.shared.service_bus_namespace}.servicebus.windows.net"
}
