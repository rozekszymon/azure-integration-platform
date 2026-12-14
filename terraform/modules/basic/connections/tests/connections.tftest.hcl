mock_provider "azurerm" {}

run "reject_namespace_sender" {
  command = plan
  variables {
    connections = { send = { from = var.object_id, to = trimsuffix(var.topic, "/topics/orders"), kind = "servicebus_topic", can = "send" } }
  }
  expect_failures = [var.connections]
}

run "reject_topic_receiver" {
  command = plan
  variables {
    connections = { read = { from = var.object_id, to = var.topic, kind = "servicebus_subscription", can = "receive" } }
  }
  expect_failures = [var.connections]
}

run "accept_subscription_receiver" {
  command = plan
  variables {
    connections = { read = { from = var.object_id, to = "${var.topic}/subscriptions/orders-reader", kind = "servicebus_subscription", can = "receive" } }
  }
}

variables {
  topic     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ServiceBus/namespaces/sb-test/topics/orders"
  storage   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/sttest"
  object_id = "11111111-1111-1111-1111-111111111111"
}

run "a_sender_gets_only_the_sender_role_on_the_topic" {
  command = plan
  variables {
    connections = { api_sends_orders = { from = var.object_id, to = var.topic, kind = "servicebus_topic", can = "send" } }
  }
  assert {
    condition     = keys(azurerm_role_assignment.connection) == ["api_sends_orders/Azure Service Bus Data Sender"]
    error_message = "A sender gets the Data Sender role and nothing else."
  }
  assert {
    condition     = azurerm_role_assignment.connection["api_sends_orders/Azure Service Bus Data Sender"].scope == var.topic
    error_message = "The sender role must be scoped to the topic."
  }
  assert {
    condition     = azurerm_role_assignment.connection["api_sends_orders/Azure Service Bus Data Sender"].principal_type == "ServicePrincipal"
    error_message = "The principal type must be sent, the pipeline identity's condition requires it."
  }
}

run "the_functions_host_gets_its_three_storage_roles" {
  command = plan
  variables {
    connections = { billing_host = { from = var.object_id, to = var.storage, kind = "storage_account", can = "host_functions" } }
  }
  assert {
    condition     = length(azurerm_role_assignment.connection) == 3
    error_message = "Hosting Functions on a storage account takes three data roles."
  }
}

run "refuses_an_action_the_catalogue_does_not_know" {
  command = plan
  variables {
    connections = { api_owns_topic = { from = var.object_id, to = var.topic, kind = "servicebus_topic", can = "manage" } }
  }
  expect_failures = [var.connections]
}

run "refuses_a_user" {
  command = plan
  variables {
    connections = { someone_sends = { from = var.object_id, to = var.topic, kind = "servicebus_topic", can = "send", principal_type = "User" } }
  }
  expect_failures = [azurerm_role_assignment.connection]
}
