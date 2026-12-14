######################################################
##########          API Management          ##########
######################################################

resource "azurerm_api_management" "api_management" {
  name                 = var.name
  location             = var.location
  resource_group_name  = var.resource_group_name
  publisher_name       = var.publisher_name
  publisher_email      = var.publisher_email
  sku_name             = var.sku
  virtual_network_type = var.virtual_network_type
  public_ip_address_id = var.public_ip_address_id

  // Older management API versions return secrets (named values, keys) in plain reads; block them.
  min_api_version               = var.min_api_version
  public_network_access_enabled = var.public_network_access_enabled

  dynamic "virtual_network_configuration" {
    for_each = var.virtual_network_type == null ? [] : [1]
    content {
      subnet_id = var.subnet_id
    }
  }

  // Should anonymous users be redirected to the sign in page?
  sign_in {
    enabled = false
  }

  // Can users sign up on the development portal?
  sign_up {
    enabled = false
    // HACK: This is just because terms_of_service is required
    terms_of_service {
      consent_required = false
      enabled          = false
      text             = ""
    }
  }

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

// The inline policy block was removed from azurerm_api_management in azurerm 4.0.
resource "azurerm_api_management_policy" "global" {
  count             = var.xml_content == null ? 0 : 1
  api_management_id = azurerm_api_management.api_management.id
  xml_content       = var.xml_content
}

######################################################
##########     API Management Logging       ##########
######################################################

resource "azurerm_api_management_logger" "apim_logger" {
  count               = var.api_management_logger_settings != null ? 1 : 0
  name                = var.api_management_logger_settings.name
  api_management_name = azurerm_api_management.api_management.name
  resource_group_name = var.resource_group_name
  resource_id         = var.api_management_logger_settings.application_insights_id

  application_insights {
    connection_string = var.api_management_logger_settings.connection_string
    // Entra ID authentication to Application Insights ("SystemAssigned" or a user-assigned identity's client ID),
    // so the Application Insights resource can disable local (key) authentication.
    identity_client_id = var.api_management_logger_settings.identity_client_id
  }

  depends_on = [azurerm_role_assignment.logger_telemetry]
}

// Entra ID authentication of the logger: the service's identity sends telemetry with Monitoring Metrics Publisher
// (role catalogue: application_insights / send_telemetry) on that Application Insights resource only.
resource "azurerm_role_assignment" "logger_telemetry" {
  count = var.api_management_logger_settings != null ? (var.api_management_logger_settings.identity_client_id == "SystemAssigned" ? 1 : 0) : 0

  scope                = var.api_management_logger_settings.application_insights_id
  role_definition_name = "Monitoring Metrics Publisher"
  principal_id         = azurerm_api_management.api_management.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_api_management_diagnostic" "apim_diagnostic" {
  count                    = (var.api_management_logger_settings != null && var.diagnostic_settings != null) ? 1 : 0
  identifier               = "applicationinsights"
  resource_group_name      = var.resource_group_name
  api_management_name      = azurerm_api_management.api_management.name
  api_management_logger_id = azurerm_api_management_logger.apim_logger[0].id

  sampling_percentage       = var.diagnostic_settings.sampling_percentage
  always_log_errors         = var.diagnostic_settings.always_log_errors
  log_client_ip             = var.diagnostic_settings.log_client_ip
  verbosity                 = var.diagnostic_settings.verbosity
  http_correlation_protocol = var.diagnostic_settings.http_correlation_protocol

  frontend_request {
    body_bytes     = var.diagnostic_settings.frontend_request_body_bytes
    headers_to_log = var.diagnostic_settings.headers_to_log_request
  }

  frontend_response {
    body_bytes     = var.diagnostic_settings.frontend_response_body_bytes
    headers_to_log = var.diagnostic_settings.headers_to_log_response
  }

  backend_request {
    body_bytes     = var.diagnostic_settings.backend_request_body_bytes
    headers_to_log = var.diagnostic_settings.headers_to_log_request
  }

  backend_response {
    body_bytes     = var.diagnostic_settings.backend_response_body_bytes
    headers_to_log = var.diagnostic_settings.headers_to_log_response
  }
}

// Gateway request logs to Log Analytics. The diagnostic setting alone sends only metrics: APIM writes
// GatewayLogs only when the "azuremonitor" diagnostic is set on its built-in Azure Monitor logger.
// Bodies are not logged (they can hold personal data or tokens); headers only from the allow lists.
resource "azurerm_api_management_diagnostic" "azure_monitor" {
  count                    = local.diagnostics_enabled ? 1 : 0
  identifier               = "azuremonitor"
  resource_group_name      = var.resource_group_name
  api_management_name      = azurerm_api_management.api_management.name
  api_management_logger_id = "${azurerm_api_management.api_management.id}/loggers/azuremonitor"

  sampling_percentage = var.gateway_logs_sampling_percentage
  always_log_errors   = true
  log_client_ip       = var.diagnostic_settings.log_client_ip
  verbosity           = var.diagnostic_settings.verbosity

  frontend_request {
    body_bytes     = 0
    headers_to_log = var.diagnostic_settings.headers_to_log_request
  }
  frontend_response {
    body_bytes     = 0
    headers_to_log = var.diagnostic_settings.headers_to_log_response
  }
  backend_request {
    body_bytes     = 0
    headers_to_log = var.diagnostic_settings.headers_to_log_request
  }
  backend_response {
    body_bytes     = 0
    headers_to_log = var.diagnostic_settings.headers_to_log_response
  }
}

data "azurerm_monitor_diagnostic_categories" "diagnostic_categories" {
  count       = local.diagnostics_enabled ? 1 : 0
  resource_id = azurerm_api_management.api_management.id
}

// Write logs and metrics to log analytics if specified
resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  count                      = local.diagnostics_enabled ? 1 : 0
  name                       = "diag-${azurerm_api_management.api_management.name}"
  target_resource_id         = azurerm_api_management.api_management.id
  log_analytics_workspace_id = var.log_analytics_workspace_id
  // Resource-specific tables (ApiManagementGatewayLogs ...) instead of the legacy AzureDiagnostics table.
  log_analytics_destination_type = "Dedicated"

  dynamic "enabled_log" {
    for_each = data.azurerm_monitor_diagnostic_categories.diagnostic_categories[0].log_category_types

    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = data.azurerm_monitor_diagnostic_categories.diagnostic_categories[0].metrics

    content {
      category = enabled_metric.value
    }
  }
}

######################################################
#############          Azure AD          #############
######################################################

// Optional Entra ID sign-in for the developer portal. Off by default: APIs are called with OAuth 2.0 tokens
// (api_management_api), the portal is not needed for that. When enabled, the app registration has only the
// delegated User.Read permission (no application permissions such as Directory.Read.All, no implicit grant),
// and its client secret is short-lived and write-only: it never lands in the plan or the state.

data "azuread_client_config" "current" {
  count = var.developer_portal_sign_in ? 1 : 0
}

resource "azuread_application" "developer_portal" {
  count            = var.developer_portal_sign_in ? 1 : 0
  display_name     = "${var.name}-developer-portal"
  owners           = concat([data.azuread_client_config.current[0].object_id], var.owners)
  sign_in_audience = "AzureADMyOrg"

  web {
    redirect_uris = concat(["${azurerm_api_management.api_management.developer_portal_url}/signin"], var.redirect_uris)
  }

  required_resource_access {
    resource_app_id = "00000003-0000-0000-c000-000000000000" # Microsoft Graph

    resource_access {
      id   = "e1fe6dd8-ba31-4d61-89e7-88639da4683d" # User.Read (delegated)
      type = "Scope"
    }
  }
}

resource "azurerm_api_management_identity_provider_aad" "identity_provider_aad" {
  count               = var.developer_portal_sign_in ? 1 : 0
  resource_group_name = var.resource_group_name
  api_management_name = azurerm_api_management.api_management.name
  client_id           = azuread_application.developer_portal[0].client_id
  client_secret       = var.developer_portal_client_secret
  allowed_tenants     = var.allowed_tenants
  signin_tenant       = var.signin_tenant
  client_library      = "MSAL-2"

  lifecycle {
    precondition {
      condition     = var.developer_portal_client_secret != null
      error_message = "Set developer_portal_client_secret when developer_portal_sign_in is true."
    }
  }
}

locals {
  // An explicit flag keeps count known at plan time when the workspace is created in the same apply.
  diagnostics_enabled = var.diagnostics_enabled != null ? var.diagnostics_enabled : var.log_analytics_workspace_id != null
}
