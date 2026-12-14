output "name" {
  value = azurerm_key_vault.key_vault.name
}

output "id" {
  value = azurerm_key_vault.key_vault.id
}

output "uri" {
  value = azurerm_key_vault.key_vault.vault_uri
}
output "tenant_id" {
  value = azurerm_key_vault.key_vault.tenant_id
}

output "security" {
  description = "Security settings as deployed, for tests and reviews: RBAC, purge protection, retention, public endpoint, firewall default action and whether the deployer holds a data role."
  value = {
    rbac_authorization_enabled    = azurerm_key_vault.key_vault.rbac_authorization_enabled
    purge_protection_enabled      = azurerm_key_vault.key_vault.purge_protection_enabled
    soft_delete_retention_days    = azurerm_key_vault.key_vault.soft_delete_retention_days
    public_network_access_enabled = azurerm_key_vault.key_vault.public_network_access_enabled
    default_action                = azurerm_key_vault.key_vault.network_acls[0].default_action
    template_deployment_enabled   = azurerm_key_vault.key_vault.enabled_for_template_deployment
    deployer_is_secrets_officer   = length(azurerm_role_assignment.current_principal) > 0
  }
}
