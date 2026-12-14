// Mocked: no Azure or Entra login.
mock_provider "azurerm" {}
mock_provider "azuread" {
  mock_data "azuread_client_config" {
    defaults = {
      object_id = "00000000-0000-0000-0000-0000000000d1"
    }
  }
}

variables {
  name                = "apim-shared-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-shared-dev-weu"
  publisher_name      = "Platform team"
  publisher_email     = "platform@example.com"
  api_management_logger_settings = {
    name                    = "appi-logger"
    application_insights_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-shared-dev-weu/providers/Microsoft.Insights/components/appi-shared-dev-weu"
    connection_string       = "InstrumentationKey=00000000-0000-0000-0000-000000000000"
  }
}

run "secure_defaults" {
  command = plan

  assert {
    condition     = length(azuread_application.developer_portal) == 0 && length(azurerm_api_management_identity_provider_aad.identity_provider_aad) == 0
    error_message = "No app registration and no client secret unless developer portal sign-in is enabled."
  }

  assert {
    condition     = azurerm_api_management.api_management.min_api_version == "2021-08-01"
    error_message = "Old management API versions must be blocked."
  }

  assert {
    condition     = azurerm_api_management_logger.apim_logger[0].application_insights[0].identity_client_id == "SystemAssigned" && length(azurerm_role_assignment.logger_telemetry) == 1
    error_message = "The logger authenticates with the service identity and gets Monitoring Metrics Publisher."
  }
}

run "portal_sign_in_needs_no_graph_application_permissions" {
  command = plan

  variables {
    developer_portal_sign_in       = true
    developer_portal_client_secret = "not-a-real-secret"
    allowed_tenants                = ["00000000-0000-0000-0000-000000000000"]
  }

  assert {
    condition     = alltrue(flatten([for r in azuread_application.developer_portal[0].required_resource_access : [for a in r.resource_access : a.type == "Scope"]]))
    error_message = "Only delegated permissions (User.Read), no application permissions such as Directory.Read.All."
  }
}

run "gateway_logs_reach_log_analytics" {
  command = plan

  variables {
    log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-shared-dev-weu/providers/Microsoft.OperationalInsights/workspaces/log-shared-dev-weu"
    diagnostics_enabled        = true
    # Only the Log Analytics path here: no Application Insights logger (and so no role on its identity).
    api_management_logger_settings = null
  }

  override_resource {
    target          = azurerm_api_management.api_management
    override_during = plan
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-shared-dev-weu/providers/Microsoft.ApiManagement/service/apim-shared-dev-weu"
    }
  }

  assert {
    condition     = azurerm_api_management_diagnostic.azure_monitor[0].identifier == "azuremonitor" && endswith(azurerm_api_management_diagnostic.azure_monitor[0].api_management_logger_id, "/loggers/azuremonitor")
    error_message = "Gateway logs need the azuremonitor diagnostic on the built-in Azure Monitor logger, not only a diagnostic setting."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.diagnostic_setting[0].log_analytics_destination_type == "Dedicated"
    error_message = "Logs go to resource-specific tables (ApiManagementGatewayLogs), not AzureDiagnostics."
  }

  assert {
    condition     = azurerm_api_management_diagnostic.azure_monitor[0].frontend_request[0].body_bytes == 0 && azurerm_api_management_diagnostic.azure_monitor[0].backend_response[0].body_bytes == 0
    error_message = "Request and response bodies are never logged."
  }
}
