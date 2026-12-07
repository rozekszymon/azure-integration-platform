output "id" {
  description = "ID of the network security group."
  value       = azurerm_network_security_group.network_security_group.id
}

output "name" {
  description = "Name of the network security group."
  value       = azurerm_network_security_group.network_security_group.name
}

output "rule_ids" {
  description = "Rule name => rule ID."
  value       = { for name, rule in azurerm_network_security_rule.rule : name => rule.id }
}
