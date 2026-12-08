// Network security group with its rules as separate resources, keyed by rule name, so adding or
// removing one rule only touches that rule.

resource "azurerm_network_security_group" "network_security_group" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_network_security_rule" "rule" {
  for_each = var.security_rules

  name                        = each.key
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.network_security_group.name
  description                 = each.value.description
  priority                    = each.value.priority
  direction                   = each.value.direction
  access                      = each.value.access
  protocol                    = each.value.protocol

  // Azure takes either the single value or the list; a list with one entry is sent as the single value.
  source_port_range            = length(each.value.source_port_ranges) == 1 ? each.value.source_port_ranges[0] : null
  source_port_ranges           = length(each.value.source_port_ranges) > 1 ? each.value.source_port_ranges : null
  destination_port_range       = length(each.value.destination_port_ranges) == 1 ? each.value.destination_port_ranges[0] : null
  destination_port_ranges      = length(each.value.destination_port_ranges) > 1 ? each.value.destination_port_ranges : null
  source_address_prefix        = length(each.value.source_address_prefixes) == 1 ? each.value.source_address_prefixes[0] : null
  source_address_prefixes      = length(each.value.source_address_prefixes) > 1 ? each.value.source_address_prefixes : null
  destination_address_prefix   = length(each.value.destination_address_prefixes) == 1 ? each.value.destination_address_prefixes[0] : null
  destination_address_prefixes = length(each.value.destination_address_prefixes) > 1 ? each.value.destination_address_prefixes : null
}

data "azurerm_monitor_diagnostic_categories" "diagnostic_categories" {
  count       = local.diagnostics_enabled ? 1 : 0
  resource_id = azurerm_network_security_group.network_security_group.id
}

resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  count                      = local.diagnostics_enabled ? 1 : 0
  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_network_security_group.network_security_group.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = data.azurerm_monitor_diagnostic_categories.diagnostic_categories[0].log_category_types

    content {
      category = enabled_log.value
    }
  }

  // NSGs have no platform metrics today; the block stays so new ones are picked up automatically.
  dynamic "enabled_metric" {
    for_each = data.azurerm_monitor_diagnostic_categories.diagnostic_categories[0].metrics

    content {
      category = enabled_metric.value
    }
  }
}

locals {
  diagnostics_enabled = var.diagnostics_enabled != null ? var.diagnostics_enabled : var.log_analytics_workspace_id != null
}
