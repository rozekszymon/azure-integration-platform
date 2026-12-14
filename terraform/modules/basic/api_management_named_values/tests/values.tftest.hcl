mock_provider "azurerm" {}

variables {
  api_management_name = "apim-test"
  resource_group_name = "rg-test"
}

run "reject_inline_secret" {
  command = plan
  variables {
    named_values = [{ name = "test-value", value = "fixture", encrypt = true }]
  }
  expect_failures = [var.named_values]
}

run "allow_reference_and_plain_setting" {
  command = plan
  variables {
    named_values = [
      { name = "test-secret", key_vault_secret_id = "https://kv-test.vault.azure.net/secrets/test" },
      { name = "region", value = "westeurope" }
    ]
  }
}
