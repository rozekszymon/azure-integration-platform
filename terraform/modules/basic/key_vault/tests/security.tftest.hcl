mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
    }
  }
}

variables {
  name                = "kv-test"
  location            = "westeurope"
  resource_group_name = "rg-test"
}

run "null_keeps_firewall" {
  command = plan
  variables {
    network_acls = null
  }
  assert {
    condition     = azurerm_key_vault.key_vault.network_acls[0].default_action == "Deny" && azurerm_key_vault.key_vault.network_acls[0].bypass == "AzureServices"
    error_message = "Null must preserve the default firewall."
  }
}

run "preserve_explicit_rules" {
  command = plan
  variables {
    network_acls = { bypass = "None", ip_rules = ["192.0.2.1/32"] }
  }
  assert {
    condition     = azurerm_key_vault.key_vault.network_acls[0].bypass == "None" && contains(azurerm_key_vault.key_vault.network_acls[0].ip_rules, "192.0.2.1/32")
    error_message = "Explicit firewall rules must survive."
  }
}

run "reject_open_firewall" {
  command = plan
  variables {
    network_acls = { default_action = "Allow" }
  }
  expect_failures = [var.network_acls]
}

run "reject_access_policies" {
  command = plan
  variables {
    enable_rbac = false
  }
  expect_failures = [var.enable_rbac]
}
