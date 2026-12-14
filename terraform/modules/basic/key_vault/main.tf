data "azurerm_client_config" "current" {}

locals {
  secret_administrator_ids = distinct(concat(
    var.secret_administrators,
    var.add_current_principal_as_administrator ? [data.azurerm_client_config.current.object_id] : []
  ))

  secret_reader_ids = [
    for object_id in distinct(var.secret_readers) : object_id
    if !contains(local.secret_administrator_ids, object_id)
  ]
}

resource "azurerm_key_vault" "key_vault" {
  name                            = var.name
  location                        = var.location
  resource_group_name             = var.resource_group_name
  tenant_id                       = data.azurerm_client_config.current.tenant_id
  sku_name                        = var.sku
  soft_delete_retention_days      = var.soft_delete_retention_days
  purge_protection_enabled        = var.purge_protection_enabled
  enabled_for_template_deployment = var.enabled_for_template_deployment
  rbac_authorization_enabled      = var.enable_rbac
  public_network_access_enabled   = var.public_network_access_enabled
  tags                            = var.tags

  // Deny by default: null means no rules, so only trusted Azure services, listed subnets and IPs get in.
  // Pass default_action = "Allow" explicitly to open the vault (not recommended).
  dynamic "network_acls" {
    for_each = [var.network_acls == null ? { bypass = "AzureServices", default_action = "Deny", ip_rules = [], virtual_network_subnet_ids = [] } : var.network_acls]

    content {
      bypass                     = network_acls.value.bypass
      default_action             = network_acls.value.default_action
      ip_rules                   = network_acls.value.ip_rules
      virtual_network_subnet_ids = network_acls.value.virtual_network_subnet_ids
    }
  }

  // Access policies are only used when RBAC authorization is disabled.
  dynamic "access_policy" {
    for_each = var.enable_rbac ? [] : local.secret_administrator_ids

    content {
      tenant_id               = data.azurerm_client_config.current.tenant_id
      object_id               = access_policy.value
      secret_permissions      = ["Get", "List", "Set", "Delete", "Recover", "Backup", "Restore", "Purge"]
      certificate_permissions = []
      key_permissions         = []
      storage_permissions     = []
    }
  }

  dynamic "access_policy" {
    for_each = var.enable_rbac ? [] : local.secret_reader_ids

    content {
      tenant_id               = data.azurerm_client_config.current.tenant_id
      object_id               = access_policy.value
      secret_permissions      = ["Get", "List"]
      certificate_permissions = []
      key_permissions         = []
      storage_permissions     = []
    }
  }
}

// Roles and principal types are limited by the role catalogue (basic/role_catalogue).
module "role_catalogue" {
  source = "../role_catalogue"
}

// With RBAC enabled, the same lists are translated into role assignments.
// The deployer gets its own count-based assignment so for_each keys only come from caller input
// (known at plan time even when this module has depends_on or the client config is read late).
resource "azurerm_role_assignment" "current_principal" {
  count = var.enable_rbac && var.add_current_principal_as_administrator ? 1 : 0

  scope                = azurerm_key_vault.key_vault.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
  principal_type       = var.current_principal_type
}

// Azure RBAC can take minutes to apply. Callers that write secrets depend on this module, so the first write
// waits here instead of failing with 403. Only runs when the assignment is created.
resource "time_sleep" "current_principal_propagation" {
  count = var.enable_rbac && var.add_current_principal_as_administrator ? 1 : 0

  create_duration = var.role_propagation_wait
  triggers = {
    role_assignment_id = azurerm_role_assignment.current_principal[0].id
  }
}

resource "azurerm_role_assignment" "secret_administrators" {
  for_each = var.enable_rbac ? toset(var.secret_administrators) : toset([])

  scope                = azurerm_key_vault.key_vault.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = each.value
  principal_type       = var.secret_principal_type

  lifecycle {
    precondition {
      condition     = contains(module.role_catalogue.principal_types, var.secret_principal_type)
      error_message = "secret_principal_type must be one of ${join(", ", module.role_catalogue.principal_types)} (role catalogue)."
    }
  }
}

resource "azurerm_role_assignment" "secret_readers" {
  for_each = var.enable_rbac ? setsubtract(toset(var.secret_readers), toset(var.secret_administrators)) : toset([])

  scope                = azurerm_key_vault.key_vault.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = each.value
  principal_type       = var.secret_principal_type

  lifecycle {
    precondition {
      condition     = contains(module.role_catalogue.principal_types, var.secret_principal_type)
      error_message = "secret_principal_type must be one of ${join(", ", module.role_catalogue.principal_types)} (role catalogue)."
    }
  }
}

data "azurerm_monitor_diagnostic_categories" "diagnostic_categories" {
  count       = local.diagnostics_enabled ? 1 : 0
  resource_id = azurerm_key_vault.key_vault.id
}

resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  count                      = local.diagnostics_enabled ? 1 : 0
  name                       = "diag-${var.name}"
  target_resource_id         = azurerm_key_vault.key_vault.id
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
