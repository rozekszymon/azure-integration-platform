locals {
  // Storage sub-services that can send diagnostics to Log Analytics.
  diagnostic_services = var.loganalytics_diagnostic_setting == null ? {} : {
    for service, settings in {
      blob  = var.loganalytics_diagnostic_setting.blob
      queue = var.loganalytics_diagnostic_setting.queue
      table = var.loganalytics_diagnostic_setting.table
      file  = var.loganalytics_diagnostic_setting.file
    } : service => settings if settings != null
  }
}

resource "azurerm_storage_account" "storage_account" {
  name                            = var.name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_kind                    = var.kind
  account_tier                    = var.tier
  account_replication_type        = var.replication_type
  https_traffic_only_enabled      = var.enable_https_traffic_only
  allow_nested_items_to_be_public = var.allow_public_access
  min_tls_version                 = var.min_tls_version
  nfsv3_enabled                   = var.nfsv3_enabled
  is_hns_enabled                  = var.is_hns_enabled
  shared_access_key_enabled       = var.shared_access_key_enabled
  local_user_enabled              = false // SFTP/local users authenticate with keys or passwords
  public_network_access           = var.public_network_access
  default_to_oauth_authentication = var.default_to_oauth_authentication
  tags                            = var.tags

  blob_properties {
    versioning_enabled = var.blob_versioning_enabled

    dynamic "cors_rule" {
      for_each = var.cors_rules

      content {
        allowed_headers    = cors_rule.value.allowed_headers
        allowed_methods    = cors_rule.value.allowed_methods
        allowed_origins    = cors_rule.value.allowed_origins
        exposed_headers    = cors_rule.value.exposed_headers
        max_age_in_seconds = cors_rule.value.max_age_in_seconds
      }
    }

    dynamic "delete_retention_policy" {
      for_each = var.delete_retention_policy_days != null ? [1] : []

      content {
        days = var.delete_retention_policy_days
      }
    }

    dynamic "container_delete_retention_policy" {
      for_each = var.container_delete_retention_policy_days != null ? [1] : []

      content {
        days = var.container_delete_retention_policy_days
      }
    }
  }

  dynamic "network_rules" {
    for_each = var.network_rules == null ? [] : [var.network_rules]

    content {
      default_action             = network_rules.value.default_action
      bypass                     = network_rules.value.bypass
      ip_rules                   = network_rules.value.ip_rules
      virtual_network_subnet_ids = network_rules.value.virtual_network_subnet_ids
    }
  }

  dynamic "azure_files_authentication" {
    for_each = var.authentication_directory_type == null ? [] : [1]

    content {
      directory_type = var.authentication_directory_type
    }
  }

  dynamic "custom_domain" {
    for_each = var.custom_domain != null ? [1] : []

    content {
      name          = var.custom_domain.name
      use_subdomain = var.custom_domain.use_subdomain
    }
  }

  lifecycle {
    precondition {
      condition     = !var.nfsv3_enabled || (var.network_rules != null && var.is_hns_enabled)
      error_message = "NFSv3 requires is_hns_enabled = true and a network_rules block that limits access."
    }
  }
}

// The inline static_website block was removed in azurerm 5.0.
resource "azurerm_storage_account_static_website" "static_website" {
  count = var.static_website != null ? 1 : 0

  storage_account_id = azurerm_storage_account.storage_account.id
  index_document     = var.static_website.index_document
  error_404_document = var.static_website.error_document
}

resource "azurerm_storage_management_policy" "storage_management_policy" {
  count = var.auto_delete_rules != null ? 1 : 0

  storage_account_id = azurerm_storage_account.storage_account.id

  dynamic "rule" {
    for_each = var.auto_delete_rules

    content {
      name    = rule.value.name
      enabled = true

      filters {
        prefix_match = rule.value.prefixes
        blob_types   = ["blockBlob"]
      }

      actions {
        base_blob {
          delete_after_days_since_modification_greater_than     = rule.value.days_after_modification
          delete_after_days_since_last_access_time_greater_than = rule.value.days_after_access
          delete_after_days_since_creation_greater_than         = rule.value.days_after_creation
        }
      }
    }
  }
}

data "azurerm_monitor_diagnostic_categories" "service" {
  for_each = local.diagnostic_services

  resource_id = "${azurerm_storage_account.storage_account.id}/${each.key}Services/default"
}

resource "azurerm_monitor_diagnostic_setting" "service" {
  for_each = local.diagnostic_services

  name                           = "diag-${each.key}-${var.name}"
  target_resource_id             = "${azurerm_storage_account.storage_account.id}/${each.key}Services/default"
  log_analytics_workspace_id     = var.loganalytics_diagnostic_setting.workspace_id
  log_analytics_destination_type = each.value.destination_type

  dynamic "enabled_log" {
    for_each = each.value.categories == null ? data.azurerm_monitor_diagnostic_categories.service[each.key].log_category_types : each.value.categories

    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metrics == null ? data.azurerm_monitor_diagnostic_categories.service[each.key].metrics : each.value.metrics

    content {
      category = enabled_metric.value
    }
  }
}

// State moves from the previous per-service resources (count) to a single for_each resource.
moved {
  from = azurerm_monitor_diagnostic_setting.blob[0]
  to   = azurerm_monitor_diagnostic_setting.service["blob"]
}

moved {
  from = azurerm_monitor_diagnostic_setting.queue[0]
  to   = azurerm_monitor_diagnostic_setting.service["queue"]
}

moved {
  from = azurerm_monitor_diagnostic_setting.table[0]
  to   = azurerm_monitor_diagnostic_setting.service["table"]
}

moved {
  from = azurerm_monitor_diagnostic_setting.file[0]
  to   = azurerm_monitor_diagnostic_setting.service["file"]
}
