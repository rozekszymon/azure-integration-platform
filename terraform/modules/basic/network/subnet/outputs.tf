output "id" {
  description = "ID of the subnet."
  value       = azurerm_subnet.subnet.id
}

output "name" {
  description = "Name of the subnet."
  value       = azurerm_subnet.subnet.name
}

output "address_prefixes" {
  description = "Address ranges of the subnet."
  value       = azurerm_subnet.subnet.address_prefixes
}

output "route_table_association_ids" {
  description = "ID of the route table association, as a list with zero or one entry."
  value       = azurerm_subnet_route_table_association.route_table[*].id
}
