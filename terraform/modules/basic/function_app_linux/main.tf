locals {
  identity_type = join(", ", compact([
    var.use_managed_identity ? "SystemAssigned" : "",
    length(var.user_assigned_identity_ids) > 0 ? "UserAssigned" : "",
  ]))

  application_stack = var.application_stack != null ? var.application_stack : (
    var.dotnet_version != "" ? {
      dotnet_version              = var.dotnet_version
      use_dotnet_isolated_runtime = var.dotnet_isolated
    } : null
  )
}

resource "azurerm_linux_function_app" "function_app" {
  name                                           = var.name
  location                                       = var.location
  resource_group_name                            = var.resource_group_name
  service_plan_id                                = var.service_plan_id
  storage_account_name                           = var.storage_account_name
  storage_account_access_key                     = var.storage_uses_managed_identity ? null : var.storage_account_access_key
  storage_uses_managed_identity                  = var.storage_uses_managed_identity ? true : null
  functions_extension_version                    = var.runtime_version
  https_only                                     = var.https_only
  public_network_access_enabled                  = var.public_network_access_enabled
  ftp_publish_basic_authentication_enabled       = var.basic_publishing_credentials_enabled
  webdeploy_publish_basic_authentication_enabled = var.basic_publishing_credentials_enabled
  key_vault_reference_identity_id                = var.key_vault_reference_identity_id
  tags                                           = var.tags

  app_settings = var.app_settings

  site_config {
    always_on                              = var.always_on
    vnet_route_all_enabled                 = var.route_all_outbound_traffic
    use_32_bit_worker                      = var.use_32_bit_worker
    app_scale_limit                        = var.app_scale_limit
    minimum_tls_version                    = var.minimum_tls_version
    ftps_state                             = "Disabled"
    http2_enabled                          = true
    application_insights_connection_string = var.application_insights_connection_string
    ip_restriction_default_action          = var.ip_restriction_default_action
    scm_use_main_ip_restriction            = var.scm_use_main_ip_restriction
    scm_ip_restriction_default_action      = local.scm_ip_restriction_default_action

    dynamic "application_stack" {
      for_each = local.application_stack == null ? [] : [local.application_stack]

      content {
        dotnet_version              = application_stack.value.dotnet_version
        use_dotnet_isolated_runtime = application_stack.value.use_dotnet_isolated_runtime
        python_version              = application_stack.value.python_version
        node_version                = application_stack.value.node_version
        java_version                = application_stack.value.java_version
        powershell_core_version     = application_stack.value.powershell_core_version
      }
    }

    dynamic "ip_restriction" {
      for_each = var.ip_restrictions

      content {
        ip_address                = ip_restriction.value.ip_address
        service_tag               = ip_restriction.value.service_tag
        virtual_network_subnet_id = ip_restriction.value.virtual_network_subnet_id
        name                      = ip_restriction.value.name
        priority                  = ip_restriction.value.priority
        action                    = ip_restriction.value.action

        dynamic "headers" {
          for_each = ip_restriction.value.headers == null ? [] : ip_restriction.value.headers

          content {
            x_azure_fdid      = headers.value.x_azure_fdid
            x_fd_health_probe = headers.value.x_fd_health_probe
            x_forwarded_for   = headers.value.x_forwarded_for
            x_forwarded_host  = headers.value.x_forwarded_host
          }
        }
      }
    }

    // The SCM (Kudu) site takes deployments, so it is never left open by accident.
    dynamic "scm_ip_restriction" {
      for_each = var.scm_use_main_ip_restriction ? [] : var.scm_ip_restrictions

      content {
        ip_address                = scm_ip_restriction.value.ip_address
        service_tag               = scm_ip_restriction.value.service_tag
        virtual_network_subnet_id = scm_ip_restriction.value.virtual_network_subnet_id
        name                      = scm_ip_restriction.value.name
        priority                  = scm_ip_restriction.value.priority
        action                    = scm_ip_restriction.value.action

        dynamic "headers" {
          for_each = scm_ip_restriction.value.headers == null ? [] : scm_ip_restriction.value.headers

          content {
            x_azure_fdid      = headers.value.x_azure_fdid
            x_fd_health_probe = headers.value.x_fd_health_probe
            x_forwarded_for   = headers.value.x_forwarded_for
            x_forwarded_host  = headers.value.x_forwarded_host
          }
        }
      }
    }
  }

  dynamic "connection_string" {
    for_each = var.connection_strings
    content {
      name  = connection_string.value.name
      type  = connection_string.value.type
      value = connection_string.value.value
    }
  }

  dynamic "identity" {
    for_each = local.identity_type == "" ? [] : [1]

    content {
      type         = local.identity_type
      identity_ids = length(var.user_assigned_identity_ids) > 0 ? var.user_assigned_identity_ids : null
    }
  }

  /*
   * VNet integration is set by a separate resource 'vnet_integration' below, so this must be ignored, see 'NOTE on regional virtual network integration:' here
   * https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_function_app
   */
  lifecycle {
    ignore_changes = [virtual_network_subnet_id]

    precondition {
      condition     = !var.scm_use_main_ip_restriction || length(var.scm_ip_restrictions) == 0
      error_message = "scm_ip_restrictions only apply with scm_use_main_ip_restriction = false."
    }
  }
}

# VNet integration

resource "azurerm_app_service_virtual_network_swift_connection" "vnet_integration" {
  count          = local.vnet_integration_enabled ? 1 : 0
  app_service_id = azurerm_linux_function_app.function_app.id
  subnet_id      = var.integration_subnet_id
}

# Logging and analytics

data "azurerm_monitor_diagnostic_categories" "diagnostic_categories" {
  count       = local.diagnostics_enabled ? 1 : 0
  resource_id = azurerm_linux_function_app.function_app.id
}

resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  count                      = local.diagnostics_enabled ? 1 : 0
  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_linux_function_app.function_app.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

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

locals {
  // An explicit flag keeps count known at plan time when the workspace is created in the same apply.
  diagnostics_enabled      = var.diagnostics_enabled != null ? var.diagnostics_enabled : var.log_analytics_workspace_id != null
  vnet_integration_enabled = var.vnet_integration_enabled != null ? var.vnet_integration_enabled : var.integration_subnet_id != null

  scm_ip_restriction_default_action = var.scm_ip_restriction_default_action != null ? var.scm_ip_restriction_default_action : var.ip_restriction_default_action
}
