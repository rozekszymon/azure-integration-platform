resource "azurerm_servicebus_namespace" "service_bus" {
  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = var.sku
  capacity                      = var.sku == "Premium" ? var.capacity : 0
  premium_messaging_partitions  = var.sku == "Premium" ? var.premium_messaging_partitions : 0
  minimum_tls_version           = var.minimum_tls_version
  local_auth_enabled            = var.local_auth_enabled
  public_network_access_enabled = var.public_network_access_enabled
  tags                          = var.tags

  // IP and virtual network rules. Virtual network (service endpoint) rules need the Premium SKU.
  dynamic "network_rule_set" {
    for_each = var.network_rule_set == null ? [] : [var.network_rule_set]

    content {
      default_action                = network_rule_set.value.default_action
      public_network_access_enabled = var.public_network_access_enabled
      trusted_services_allowed      = network_rule_set.value.trusted_services_allowed
      ip_rules                      = network_rule_set.value.ip_rules

      dynamic "network_rules" {
        for_each = network_rule_set.value.subnet_ids

        content {
          subnet_id                            = network_rules.value
          ignore_missing_vnet_service_endpoint = false
        }
      }
    }
  }

  dynamic "identity" {
    for_each = var.identity_type == null ? [] : [1]

    content {
      type         = var.identity_type
      identity_ids = length(var.user_assigned_identity_ids) > 0 ? var.user_assigned_identity_ids : null
    }
  }
}

resource "azurerm_servicebus_namespace_authorization_rule" "authorization_rule" {
  count        = var.authorization_rule == null ? 0 : 1
  name         = "${var.name}-authorization-rule"
  namespace_id = azurerm_servicebus_namespace.service_bus.id

  listen = var.authorization_rule.listen
  send   = var.authorization_rule.send
  manage = var.authorization_rule.manage
}

data "azurerm_monitor_diagnostic_categories" "diagnostic_categories" {
  count       = local.diagnostics_enabled ? 1 : 0
  resource_id = azurerm_servicebus_namespace.service_bus.id
}

resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  count                      = local.diagnostics_enabled ? 1 : 0
  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_servicebus_namespace.service_bus.id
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
  diagnostics_enabled = var.diagnostics_enabled != null ? var.diagnostics_enabled : var.log_analytics_workspace_id != null
}
