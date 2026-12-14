// Security first, planned against mocked providers: exact data roles, locked vault, write-only secrets.
mock_provider "azapi" {}
mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
    }
  }
}

variables {
  location                  = "westeurope"
  resource_group_name       = "rg-test"
  function_app_name         = "func-test"
  storage_account_name      = "sttest"
  existing_service_plan_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Web/serverFarms/asp-test"
  existing_service_plan_sku = "P1v3"
  queue_id                  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ServiceBus/namespaces/sb-test/queues/invoices"
}

run "reject_namespace_in_sender_topic_ids" {
  command = plan
  variables {
    service_bus = {
      namespace_id              = trimsuffix(var.queue_id, "/queues/invoices")
      fully_qualified_namespace = "sb-test.servicebus.windows.net"
      sender_topic_ids          = { orders = trimsuffix(var.queue_id, "/queues/invoices") }
    }
  }
  expect_failures = [azurerm_role_assignment.service_bus_sender]
}

run "a_declared_connection_brings_only_its_role" {
  command = plan

  variables {
    connections = {
      sends_invoices = { to = var.queue_id, kind = "servicebus_queue", can = "send" }
    }
  }

  assert {
    condition     = output.security.connection_roles == { sends_invoices = ["Azure Service Bus Data Sender"] }
    error_message = "Sending to a queue gives Data Sender on that queue, not Receiver and not the namespace."
  }

  assert {
    condition     = module.connections.connections_map.sends_invoices.to == var.queue_id
    error_message = "The role is scoped to the queue the app sends to."
  }
}

run "the_dedicated_vault_is_closed_and_the_deployer_has_no_data_role" {
  command = plan

  variables {
    dedicated_key_vault = { name = "kv-test" }
  }

  assert {
    condition = (
      output.security.key_vault.default_action == "Deny" && output.security.key_vault.purge_protection_enabled &&
      output.security.key_vault.soft_delete_retention_days == 90 && !output.security.key_vault.deployer_is_secrets_officer
    )
    error_message = "A new vault denies by default, keeps purge protection and 90 days, and the deployer gets no data role."
  }

  assert {
    condition     = length(azurerm_key_vault_secret.secret) == 0
    error_message = "No secret is written unless key_vault_secret_names asks for one."
  }
}

run "a_secret_is_written_write_only" {
  command = plan

  variables {
    dedicated_key_vault     = { name = "kv-test", purge_protection_enabled = false, soft_delete_retention_days = 7 }
    key_vault_secret_names  = ["ExternalApi--ClientSecret"]
    key_vault_secret_values = { "ExternalApi--ClientSecret" = "not-a-real-secret" }
  }

  assert {
    condition     = output.security.key_vault.deployer_is_secrets_officer
    error_message = "Writing a secret needs Secrets Officer for the deployer, and only then."
  }

  assert {
    condition     = azurerm_key_vault_secret.secret["ExternalApi--ClientSecret"].value_wo_version == 1
    error_message = "Secrets are written with value_wo and a version, so the value never reaches the state."
  }
}

run "refuses_a_connection_the_catalogue_does_not_know" {
  command = plan

  variables {
    connections = {
      manages_invoices = { to = var.queue_id, kind = "servicebus_queue", can = "manage" }
    }
  }

  expect_failures = [var.connections]
}
