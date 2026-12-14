output "namespace_id" {
  value = module.namespace.namespace_id
}

output "namespace_name" {
  value = module.namespace.name
}

output "endpoint" {
  description = "Namespace endpoint (https://<name>.servicebus.windows.net:443/). Use the host part as fully qualified namespace for managed identity clients."
  value       = module.namespace.endpoint
}

output "queue_ids" {
  value = { for name, queue in module.queue : name => queue.id }
}

output "topic_ids" {
  value = { for name, topic in module.topic : name => topic.id }
}

output "subscription_ids" {
  description = "Map of \"topic/subscription\" to subscription ID."
  value       = { for key, subscription in module.subscription : key => subscription.id }
}

output "security" {
  description = "Security settings of the namespace as deployed (local_auth_enabled, public_network_access_enabled, minimum_tls_version)."
  value       = module.namespace.security
}
