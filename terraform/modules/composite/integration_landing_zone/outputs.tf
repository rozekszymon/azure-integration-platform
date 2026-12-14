output "resource_group_name" {
  value = local.resource_group_name
}

output "location" {
  value = var.location
}

output "tags" {
  description = "Tags used by the landing zone, handy for workloads deployed on top of it."
  value       = local.tags
}

output "names" {
  description = "Resource names that were used."
  value       = local.names
}

output "log_analytics_workspace_id" {
  value = module.monitoring.log_analytics_workspace_id
}

output "application_insights_id" {
  value = module.monitoring.application_insights_id
}

output "application_insights_connection_string" {
  value     = module.monitoring.application_insights_connection_string
  sensitive = true
}

output "key_vault_id" {
  value = module.key_vault.id
}

output "key_vault_uri" {
  value = module.key_vault.uri
}

output "service_bus_namespace_id" {
  value = module.service_bus.namespace_id
}

output "service_bus_fully_qualified_namespace" {
  description = "<name>.servicebus.windows.net, for identity-based clients and Function triggers."
  value       = "${module.service_bus.namespace_name}.servicebus.windows.net"
}

output "service_bus_topic_ids" {
  value = module.service_bus.topic_ids
}

output "service_bus_queue_ids" {
  value = module.service_bus.queue_ids
}

output "service_bus_subscription_ids" {
  value = module.service_bus.subscription_ids
}

output "workload_identity" {
  description = "Shared user-assigned identity (id, client_id, principal_id), or null."
  value = var.create_workload_identity ? {
    id           = module.workload_identity[0].id
    client_id    = module.workload_identity[0].client_id
    principal_id = module.workload_identity[0].principal_id
  } : null
}

output "private_endpoint_ip_addresses" {
  description = "Sub-resource (vault, namespace) => private IP address of its private endpoint."
  value       = { for key, endpoint in module.private_endpoint : key => endpoint.private_ip_address }
}

output "security" {
  description = "Security settings as deployed, for tests and reviews: the Service Bus namespace, the Key Vault, and the roles of the shared identity (none: declare connections instead)."
  value = {
    service_bus = module.service_bus.security
    key_vault   = module.key_vault.security
  }
}
