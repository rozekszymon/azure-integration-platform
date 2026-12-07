output "id" {
  description = "ID of the virtual network."
  value       = azurerm_virtual_network.virtual_network.id
}

output "name" {
  description = "Name of the virtual network."
  value       = azurerm_virtual_network.virtual_network.name
}

output "resource_group_name" {
  description = "Resource group of the virtual network (subnets must be created in the same one)."
  value       = azurerm_virtual_network.virtual_network.resource_group_name
}

output "address_space" {
  description = "Address ranges of the virtual network."
  value       = azurerm_virtual_network.virtual_network.address_space
}
