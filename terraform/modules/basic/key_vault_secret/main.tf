// Builds the reference to an existing secret without reading its value, so the value never reaches the plan file
// or the state. The app reads it at runtime with its own identity (Key Vault Secrets User).
data "azurerm_key_vault" "vault" {
  name                = provider::azurerm::parse_resource_id(var.key_vault_id).resource_name
  resource_group_name = provider::azurerm::parse_resource_id(var.key_vault_id).resource_group_name
}
