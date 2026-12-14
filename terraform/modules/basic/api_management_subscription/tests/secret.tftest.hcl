mock_provider "azurerm" {
  mock_data "azurerm_api_management_product" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ApiManagement/service/apim-test/products/orders"
    }
  }
}

run "write_versioned_key" {
  command = plan
  variables {
    name                = "orders-client"
    api_management_name = "apim-test"
    resource_group_name = "rg-test"
    product_name        = "orders"
    key_vault_secret = {
      name         = "orders-key"
      key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.KeyVault/vaults/kv-test"
      version      = 2
    }
  }
  assert {
    condition     = azurerm_key_vault_secret.primary_key[0].value_wo_version == 2
    error_message = "The write-only secret must track the caller's rotation version."
  }
}
