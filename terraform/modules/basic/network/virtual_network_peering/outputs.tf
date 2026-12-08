output "id" {
  description = "ID of the peering."
  value       = azurerm_virtual_network_peering.peering.id
}

output "name" {
  description = "Name of the peering."
  value       = azurerm_virtual_network_peering.peering.name
}
