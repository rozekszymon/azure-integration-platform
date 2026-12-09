mock_provider "azurerm" {}

variables {
  scope     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ServiceBus/namespaces/sb-test"
  object_id = "11111111-1111-1111-1111-111111111111"
}

run "catalogue_role_for_a_service_principal" {
  command = plan
  variables {
    roles = [{ object_id = var.object_id, principal_type = "ServicePrincipal", role_name = "Azure Service Bus Data Receiver", scope = var.scope }]
  }
}

run "catalogue_role_by_definition_id" {
  command = plan
  variables {
    roles = [{ object_id = var.object_id, principal_type = "Group", role_definition_id = "/providers/Microsoft.Authorization/roleDefinitions/69a216fc-b8fb-44d8-bc22-1f3c2cd27a39", scope = var.scope }]
  }
}

run "refuses_a_role_outside_the_catalogue" {
  command = plan
  variables {
    roles = [{ object_id = var.object_id, principal_type = "ServicePrincipal", role_name = "Contributor", scope = var.scope }]
  }
  expect_failures = [azurerm_role_assignment.role_assignment]
}

run "refuses_a_user" {
  command = plan
  variables {
    roles = [{ object_id = var.object_id, principal_type = "User", role_name = "Key Vault Secrets User", scope = var.scope }]
  }
  expect_failures = [azurerm_role_assignment.role_assignment]
}
