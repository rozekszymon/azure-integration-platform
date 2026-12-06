// Runs a full plan against a mocked azurerm provider: no Azure credentials needed.
// It proves that all count/for_each expressions are known at plan time when the
// layers are wired together in one apply.
mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
    }
  }

  mock_data "azurerm_monitor_diagnostic_categories" {
    defaults = {
      log_category_types = ["AuditEvent"]
      metrics            = ["AllMetrics"]
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
}

run "plan_dev" {
  command = plan

  assert {
    condition     = module.subscriber_names.application.key_vault == "kvorderssubscriberdevweu"
    error_message = "Key Vault names must be compact and at most 24 characters."
  }

  assert {
    condition     = module.workload.sku_name == "B1"
    error_message = "dev should use the non-production plan SKU."
  }

  assert {
    condition     = length(module.subscriber.service_bus_subscription_ids) == 1
    error_message = "The subscriber should own one subscription."
  }
  assert {
    condition     = keys(module.publisher.service_bus_sender_role_assignment_ids) == ["orders"]
    error_message = "The publisher must get Azure Service Bus Data Sender on the orders topic."
  }
}

run "plan_prd" {
  command = plan

  variables {
    environment = "prd"
  }

  assert {
    condition     = module.workload.sku_name == "P1v3"
    error_message = "prd should use the production plan SKU."
  }
}
