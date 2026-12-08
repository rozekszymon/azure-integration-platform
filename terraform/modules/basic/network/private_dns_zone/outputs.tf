output "id" {
  description = "ID of the private DNS zone."
  value       = azurerm_private_dns_zone.zone.id
}

output "name" {
  description = "Name of the private DNS zone."
  value       = azurerm_private_dns_zone.zone.name
}

output "virtual_network_link_ids" {
  description = "Link name => link ID."
  value       = { for name, link in azurerm_private_dns_zone_virtual_network_link.link : name => link.id }
}
