output "resource_group_name" {
  description = "Resource group of the network."
  value       = local.resource_group_name
}

output "virtual_network_id" {
  description = "ID of the virtual network."
  value       = module.virtual_network.id
}

output "virtual_network_name" {
  description = "Name of the virtual network."
  value       = module.virtual_network.name
}

output "subnet_ids" {
  description = "Subnet key => subnet ID. Pass these to function_app_stack (integration_subnet_id, private_endpoint.subnet_id) and to service firewalls."
  value       = { for key, subnet in module.subnet : key => subnet.id }
}

output "network_security_group_ids" {
  description = "Subnet key => NSG ID."
  value       = { for key, nsg in module.network_security_group : key => nsg.id }
}

output "route_table_id" {
  description = "ID of the firewall route table, or null."
  value       = local.route_table_enabled ? module.route_table[0].id : null
}

output "private_dns_zone_ids" {
  description = "Service key => private DNS zone ID (key_vault, service_bus, blob, ...). Pass the map as private_endpoint.private_dns_zone_ids."
  value       = { for key, zone in module.private_dns_zone : key => zone.id }
}
