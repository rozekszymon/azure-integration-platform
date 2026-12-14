// Mocked: checks that an operation requires its exact app role.
mock_provider "azurerm" {}

variables {
  operation_id           = "create-order"
  description            = "Create an order"
  http_method            = "POST"
  url_template           = "/orders"
  operation_display_name = "Create order"
  api_name               = "orders"
  api_management_name    = "apim-shared-dev-weu"
  resource_group_name    = "rg-shared-dev-weu"
  required_roles         = ["Orders.Write"]
}

run "write_needs_write_role" {
  command = plan

  assert {
    condition = (
      strcontains(azurerm_api_management_api_operation_policy.operation-policies.xml_content, "Intersect(new [] { &quot;Orders.Write&quot; })") &&
      strcontains(azurerm_api_management_api_operation_policy.operation-policies.xml_content, "<set-status code=\"403\"")
    )
    error_message = "A token without Orders.Write must get 403 on this operation."
  }
}

run "reject_empty_roles" {
  command = plan

  variables {
    required_roles = []
  }

  expect_failures = [var.required_roles]
}

run "reject_malformed_role" {
  command = plan
  variables {
    required_roles = ["Orders.Write&"]
  }
  expect_failures = [var.required_roles]
}
