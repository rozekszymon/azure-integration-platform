output "always_on" {
  description = "Whether Always On is enabled on the Function App."
  value       = local.always_on
}

output "function_app_id" {
  value = module.function_app.id
}

output "function_app_name" {
  value = module.function_app.name
}

output "default_hostname" {
  value = module.function_app.default_hostname
}

output "principal_id" {
  description = "Principal ID of the Function App's system-assigned identity."
  value       = module.function_app.principal_id
}

output "service_plan_id" {
  value = local.service_plan_id
}

output "storage_account_id" {
  value = module.storage_account.id
}

output "storage_account_name" {
  value = module.storage_account.name
}

output "resource_group_name" {
  value = local.resource_group_name
}

output "key_vault_id" {
  description = "ID of the Key Vault the app uses (dedicated or existing), or null."
  value       = local.key_vault_id
}

output "key_vault_uri" {
  value = local.key_vault_uri
}

output "application_insights_connection_string" {
  value     = local.application_insights_connection_string
  sensitive = true
}

output "service_bus_subscription_ids" {
  value = { for name, subscription in module.service_bus_subscription : name => subscription.id }
}

output "service_bus_sender_role_assignment_ids" {
  description = "Azure Service Bus Data Sender role assignment IDs, by topic name."
  value       = { for name, ra in azurerm_role_assignment.service_bus_sender : name => ra.id }
}

output "private_endpoint_ip_addresses" {
  description = "Endpoint key (sites, blob, queue, table, key_vault) => private IP address."
  value       = { for key, endpoint in module.private_endpoint : key => endpoint.private_ip_address }
}
