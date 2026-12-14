data "azurerm_api_management_product" "product" {
  count = var.product_name == null ? 0 : 1

  product_id          = var.product_name
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name
}

// A subscription key for a consumer that cannot use OAuth 2.0 (a third party). Internal callers (Function Apps,
// services) don't get keys: they call with an Entra token and an app role (api_management_api callers).
// Scope it to a product, never to all APIs.
resource "azurerm_api_management_subscription" "subscription" {
  subscription_id     = var.name
  display_name        = var.display_name != null ? var.display_name : var.name
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name
  product_id          = var.product_name == null ? null : data.azurerm_api_management_product.product[0].id
  state               = var.state
  allow_tracing       = var.allow_tracing
}

// Optionally store the primary key in Key Vault for the consumer to read.
resource "azurerm_key_vault_secret" "primary_key" {
  count = var.key_vault_secret == null ? 0 : 1

  name             = var.key_vault_secret.name
  key_vault_id     = var.key_vault_secret.key_vault_id
  value_wo         = azurerm_api_management_subscription.subscription.primary_key
  value_wo_version = var.key_vault_secret.version
  content_type     = "APIM subscription key"
}
