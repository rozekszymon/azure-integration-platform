output "shared_resource_group_name" {
  value = module.landing_zone.resource_group_name
}

output "service_bus_fully_qualified_namespace" {
  value = module.landing_zone.service_bus_fully_qualified_namespace
}

output "workload_service_plan_sku" {
  value = module.workload.sku_name
}

output "publisher_hostname" {
  value = module.publisher.default_hostname
}

output "subscriber_hostname" {
  value = module.subscriber.default_hostname
}

output "publisher_function_app_name" {
  description = "Used by the pipelines to deploy the publisher code."
  value       = module.publisher.function_app_name
}

output "publisher_resource_group_name" {
  value = module.publisher.resource_group_name
}

output "subscriber_function_app_name" {
  description = "Used by the pipelines to deploy the subscriber code."
  value       = module.subscriber.function_app_name
}

output "subscriber_resource_group_name" {
  value = module.subscriber.resource_group_name
}

output "virtual_network_id" {
  description = "ID of the integration virtual network, or null when network_mode is public."
  value       = local.networked ? module.network[0].virtual_network_id : null
}

output "deployer_firewalls" {
  description = "Storage accounts behind a firewall that Terraform itself reaches through the data plane. The pipelines add their agent IP to these for the deploy and remove it afterwards (open_data_plane_firewalls). The Key Vaults are not listed: Terraform writes no secrets, so they stay closed."
  value       = local.networked ? [module.publisher.storage_account_id, module.subscriber.storage_account_id] : []
}

output "deployer_scm_sites" {
  description = "Function Apps whose SCM (Kudu) site denies all public traffic. The pipelines allow their agent IP there only for the code deploy and remove it afterwards (open_data_plane_firewalls)."
  value       = local.private_endpoints ? [module.publisher.function_app_id, module.subscriber.function_app_id] : []
}
