// Inbound access of the app and its SCM (Kudu) site, planned against a mocked azurerm provider.
mock_provider "azurerm" {}

variables {
  name                          = "func-test"
  location                      = "westeurope"
  resource_group_name           = "rg-test"
  service_plan_id               = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Web/serverFarms/asp-test"
  storage_account_name          = "sttest"
  storage_uses_managed_identity = true
}

run "scm_follows_the_app_by_default" {
  command = plan

  variables {
    ip_restriction_default_action = "Deny"
  }

  assert {
    condition     = azurerm_linux_function_app.function_app.site_config[0].scm_use_main_ip_restriction && output.inbound_access.scm_default_action == "Deny"
    error_message = "Without own SCM rules the SCM site must use the app's rules."
  }
}

run "scm_with_its_own_rules" {
  command = plan

  variables {
    ip_restriction_default_action     = "Deny"
    scm_use_main_ip_restriction       = false
    scm_ip_restriction_default_action = "Deny"
    scm_ip_restrictions               = [{ name = "build-agents", service_tag = "AzureDevOps", priority = 100, action = "Allow" }]
  }

  assert {
    condition     = length(azurerm_linux_function_app.function_app.site_config[0].scm_ip_restriction) == 1 && azurerm_linux_function_app.function_app.site_config[0].scm_ip_restriction_default_action == "Deny"
    error_message = "The SCM site must get its own rules and default action."
  }
}

run "refuses_scm_rules_that_would_be_ignored" {
  command = plan

  variables {
    scm_ip_restrictions = [{ name = "build-agents", service_tag = "AzureDevOps", priority = 100, action = "Allow" }]
  }

  expect_failures = [azurerm_linux_function_app.function_app]
}
