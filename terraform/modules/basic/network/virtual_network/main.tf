// One virtual network. Subnets are separate resources (see the subnet module), so adding a subnet
// never rewrites the VNet and subnets can be owned by different layers or pipelines.

resource "azurerm_virtual_network" "virtual_network" {
  name                    = var.name
  location                = var.location
  resource_group_name     = var.resource_group_name
  address_space           = var.address_space
  dns_servers             = var.dns_servers
  flow_timeout_in_minutes = var.flow_timeout_in_minutes
  tags                    = var.tags

  dynamic "ddos_protection_plan" {
    for_each = var.ddos_protection_plan == null ? [] : [var.ddos_protection_plan]

    content {
      id     = ddos_protection_plan.value.id
      enable = true
    }
  }

  dynamic "encryption" {
    for_each = var.encryption_enforcement == null ? [] : [var.encryption_enforcement]

    content {
      enforcement = encryption.value
    }
  }
}

data "azurerm_monitor_diagnostic_categories" "diagnostic_categories" {
  count       = local.diagnostics_enabled ? 1 : 0
  resource_id = azurerm_virtual_network.virtual_network.id
}

resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  count                      = local.diagnostics_enabled ? 1 : 0
  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_virtual_network.virtual_network.id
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
