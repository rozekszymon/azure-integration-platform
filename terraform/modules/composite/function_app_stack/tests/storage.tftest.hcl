// Storage access of the Functions host, planned against mocked providers.
mock_provider "azapi" {}
mock_provider "azurerm" {}

variables {
  location             = "westeurope"
  resource_group_name  = "rg-test"
  function_app_name    = "func-test"
  storage_account_name = "sttest"
}

run "dedicated_plan_uses_identity_without_shared_key" {
  command = plan

  variables {
    existing_service_plan_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Web/serverFarms/asp-test"
    existing_service_plan_sku = "P1v3"
  }

  assert {
    condition     = output.storage_uses_managed_identity && !output.storage_shared_access_key_enabled
    error_message = "On a Dedicated plan the host uses its identity and the account has no Shared Key."
  }

  assert {
    condition     = toset(keys(azurerm_role_assignment.storage)) == toset(["Storage Blob Data Owner", "Storage Queue Data Contributor", "Storage Table Data Contributor"])
    error_message = "The host identity needs blob, queue and table data roles on its storage."
  }
}

run "consumption_plan_keeps_shared_key_for_the_content_share" {
  command = plan

  variables {
    service_plan_name = "asp-test"
    service_plan_sku  = "Y1"
  }

  assert {
    condition     = output.storage_uses_managed_identity && output.storage_shared_access_key_enabled
    error_message = "Consumption keeps Shared Key: its Azure Files content share has no managed identity support."
  }
}

run "access_key_connection_when_asked" {
  command = plan

  variables {
    existing_service_plan_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Web/serverFarms/asp-test"
    storage_uses_managed_identity = false
  }

  assert {
    condition     = output.storage_shared_access_key_enabled && length(azurerm_role_assignment.storage) == 0
    error_message = "Without the managed identity the account keeps Shared Key and the host gets no data roles."
  }
}
