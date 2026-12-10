output "id" {
  value = azurerm_linux_function_app.function_app.id
}

output "name" {
  value = azurerm_linux_function_app.function_app.name
}

output "default_hostname" {
  value = azurerm_linux_function_app.function_app.default_hostname
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity, or null."
  value       = var.use_managed_identity ? azurerm_linux_function_app.function_app.identity[0].principal_id : null
}

output "inbound_access" {
  description = "How the app and its SCM (Kudu) site accept public traffic: public_network_access_enabled, default_action, scm_uses_main_rules and scm_default_action."
  value = {
    public_network_access_enabled = var.public_network_access_enabled
    default_action                = var.ip_restriction_default_action
    scm_uses_main_rules           = var.scm_use_main_ip_restriction
    scm_default_action            = var.scm_use_main_ip_restriction ? var.ip_restriction_default_action : local.scm_ip_restriction_default_action
  }
}

output "outbound_ip_address_list" {
  value = azurerm_linux_function_app.function_app.outbound_ip_address_list
}
