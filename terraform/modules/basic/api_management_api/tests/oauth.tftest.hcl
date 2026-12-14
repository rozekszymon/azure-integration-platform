// Mocked: no Azure or Entra login. Checks the OAuth 2.0 posture of the API.
mock_provider "azurerm" {}
mock_provider "random" {
  mock_resource "random_uuid" {
    defaults = {
      result = "00000000-0000-0000-0000-0000000000f1"
    }
  }
}
mock_provider "azuread" {
  mock_data "azuread_client_config" {
    defaults = {
      object_id = "00000000-0000-0000-0000-0000000000d1"
      tenant_id = "00000000-0000-0000-0000-000000000000"
    }
  }
  mock_resource "azuread_service_principal" {
    defaults = {
      object_id = "00000000-0000-0000-0000-0000000000e1"
    }
  }
  mock_resource "azuread_application" {
    defaults = {
      client_id = "00000000-0000-0000-0000-0000000000aa"
      app_role_ids = {
        "Orders.Read"  = "00000000-0000-0000-0000-000000000001"
        "Orders.Write" = "00000000-0000-0000-0000-000000000002"
      }
    }
  }
}

variables {
  resource_group_name       = "rg-shared-dev-weu"
  api_management_name       = "apim-shared-dev-weu"
  tenant_id                 = "00000000-0000-0000-0000-000000000000"
  application_name          = "Orders API (dev)"
  managed_identity_resource = "api://orders-backend"

  api_settings = {
    name              = "Orders"
    service_url       = "https://func-orders-dev-weu.azurewebsites.net/api"
    revision          = "1"
    basepath          = "orders"
    openapi_file_path = "tests/openapi.yaml"
  }

  app_roles = {
    "Orders.Read"  = { display_name = "Read orders", description = "Read orders" }
    "Orders.Write" = { display_name = "Write orders", description = "Create orders" }
  }

  callers = {
    publisher = { principal_object_id = "00000000-0000-0000-0000-0000000000b1", roles = ["Orders.Write"] }
    reporting = { principal_object_id = "00000000-0000-0000-0000-0000000000b2", roles = ["Orders.Read"] }
  }
}

run "oauth_defaults" {
  command = apply

  assert {
    condition     = azuread_service_principal.application.app_role_assignment_required
    error_message = "Only principals with an app role may get a token for the API."
  }

  assert {
    condition = (
      strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "<validate-azure-ad-token tenant-id=\"00000000-0000-0000-0000-000000000000\"") &&
      strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "<audience>api://orders</audience>") &&
      strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "<claim name=\"roles\" match=\"any\">") &&
      strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "<value>Orders.Read</value>") &&
      strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "output-token-variable-name=\"jwt\"")
    )
    error_message = "The API policy must validate tenant, audience and roles with validate-azure-ad-token."
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "<authentication-managed-identity resource=\"api://orders-backend\"")
    error_message = "The default backend authentication is API Management's managed identity."
  }

  assert {
    condition     = !azurerm_api_management_api.api.subscription_required && !azurerm_api_management_product.product.subscription_required
    error_message = "No subscription keys by default: callers use OAuth 2.0."
  }

  assert {
    condition     = output.caller_role_assignments == { "publisher/Orders.Write" = "Orders.Write", "reporting/Orders.Read" = "Orders.Read" }
    error_message = "Each caller gets exactly its declared roles."
  }

  assert {
    condition     = length(azuread_app_role_assignment.caller) == 2 && azuread_app_role_assignment.caller["publisher/Orders.Write"].app_role_id == "00000000-0000-0000-0000-000000000002"
    error_message = "The publisher gets only Orders.Write."
  }

  assert {
    condition     = !strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "client_secret=") && !strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "authentication-basic")
    error_message = "No secrets in the policy for a managed identity backend."
  }
}

run "client_allow_list" {
  command = plan

  variables {
    allowed_client_application_ids = ["00000000-0000-0000-0000-0000000000c1"]
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "<application-id>00000000-0000-0000-0000-0000000000c1</application-id>")
    error_message = "Allowed client applications go into client-application-ids."
  }
}

run "third_party_backend_reads_named_values" {
  command = plan

  variables {
    backend_type = "basic-auth"
    basic_auth_settings = {
      username_named_value = "erp-user"
      password_named_value = "erp-password"
    }
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.api_policy.xml_content, "password=\"{{erp-password}}\"")
    error_message = "Backend secrets come from Key Vault-backed named values, never from the state."
  }
}

run "caller_with_unknown_role_fails" {
  command = plan

  variables {
    callers = {
      intruder = { principal_object_id = "00000000-0000-0000-0000-0000000000b9", roles = ["Orders.Admin"] }
    }
  }

  expect_failures = [var.callers]
}

run "api_without_roles_fails" {
  command = plan

  variables {
    app_roles = {}
    callers   = {}
  }

  expect_failures = [var.app_roles]
}

run "logging_authorization_header_fails" {
  command = plan

  variables {
    api_diagnostic_settings = {
      sampling_percentage       = 5
      always_log_errors         = true
      log_client_ip             = true
      verbosity                 = "information"
      http_correlation_protocol = "W3C"
      headers_to_log_request    = ["Authorization"]
      headers_to_log_response   = []
    }
  }

  expect_failures = [var.api_diagnostic_settings]
}
