mock_provider "azurerm" {}

run "reject_access_policies" {
  command = plan
  variables {
    name                = "kv-test"
    location            = "westeurope"
    resource_group_name = "rg-test"
    enable_rbac         = false
  }
  expect_failures = [var.enable_rbac]
}
