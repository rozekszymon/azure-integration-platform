// Integration landing zone: the shared base for an Azure integration platform
// (resource group, Log Analytics + Application Insights, RBAC Key Vault, Service Bus with its topology
// and a shared user-assigned identity for workloads), with diagnostics wired to the workspace.

locals {
  base_name    = join("-", compact([var.workload, var.environment, var.location_short]))
  compact_name = replace(local.base_name, "-", "")
  suffix       = var.name_suffix == "" ? "" : "-${var.name_suffix}"

  names = merge({
    resource_group       = "rg-${local.base_name}"
    log_analytics        = "log-${local.base_name}"
    application_insights = "appi-${local.base_name}"
    key_vault            = substr("kv${local.compact_name}${var.name_suffix}", 0, 24)
    service_bus          = "sbns-${local.base_name}${local.suffix}"
    identity             = "id-${local.base_name}"
  }, var.name_overrides)

  tags = merge({
    workload    = var.workload
    environment = var.environment
    managed_by  = "terraform"
  }, var.tags)

  resource_group_name = var.create_resource_group ? module.resource_group[0].name : var.resource_group_name

  identity_roles = var.create_workload_identity ? {
    key_vault_secrets_user = {
      scope = module.key_vault.id
      role  = "Key Vault Secrets User"
    }
    service_bus_data_sender = {
      scope = module.service_bus.namespace_id
      role  = "Azure Service Bus Data Sender"
    }
    service_bus_data_receiver = {
      scope = module.service_bus.namespace_id
      role  = "Azure Service Bus Data Receiver"
    }
    monitoring_metrics_publisher = {
      scope = module.monitoring.application_insights_id
      role  = "Monitoring Metrics Publisher"
    }
  } : {}
}

check "service_bus_network" {
  assert {
    condition     = var.service_bus_sku == "Premium" || (var.private_endpoint == null && try(length(var.service_bus_network_rule_set.subnet_ids), 0) == 0)
    error_message = "Service Bus private endpoints and virtual network rules need service_bus_sku = \"Premium\"."
  }
}

check "resource_group_name" {
  assert {
    condition     = var.create_resource_group || var.resource_group_name != null
    error_message = "Set resource_group_name when create_resource_group is false."
  }
}

module "resource_group" {
  source = "../../basic/resource_group"
  count  = var.create_resource_group ? 1 : 0

  name         = local.names.resource_group
  location     = var.location
  cannotdelete = var.resource_group_delete_lock
  tags         = local.tags
}

module "monitoring" {
  source = "../monitoring"

  location                     = var.location
  resource_group_name          = local.resource_group_name
  log_analytics_workspace_name = local.names.log_analytics
  application_insights_name    = local.names.application_insights
  retention_in_days            = var.log_retention_in_days
  daily_quota_gb               = var.log_daily_quota_gb
  tags                         = local.tags
}

module "key_vault" {
  source = "../../basic/key_vault"

  name                                   = local.names.key_vault
  location                               = var.location
  resource_group_name                    = local.resource_group_name
  enable_rbac                            = true
  purge_protection_enabled               = var.key_vault_purge_protection_enabled
  soft_delete_retention_days             = var.key_vault_soft_delete_retention_days
  public_network_access_enabled          = var.key_vault_public_network_access_enabled
  network_acls                           = var.key_vault_network_acls
  add_current_principal_as_administrator = true
  secret_administrators                  = var.key_vault_administrators
  log_analytics_workspace_id             = module.monitoring.log_analytics_workspace_id
  diagnostics_enabled                    = true
  tags                                   = local.tags
}

module "service_bus" {
  source = "../service_bus_messaging"

  name                          = local.names.service_bus
  location                      = var.location
  resource_group_name           = local.resource_group_name
  sku                           = var.service_bus_sku
  local_auth_enabled            = var.service_bus_local_auth_enabled
  public_network_access_enabled = var.service_bus_public_network_access_enabled
  network_rule_set              = var.service_bus_network_rule_set
  queues                        = var.service_bus_queues
  topics                        = var.service_bus_topics
  log_analytics_workspace_id    = module.monitoring.log_analytics_workspace_id
  diagnostics_enabled           = true
  tags                          = local.tags
}

module "workload_identity" {
  source = "../../basic/user_assigned_identity"
  count  = var.create_workload_identity ? 1 : 0

  name                = local.names.identity
  location            = var.location
  resource_group_name = local.resource_group_name
  tags                = local.tags
}

resource "azurerm_role_assignment" "workload_identity" {
  for_each = local.identity_roles

  scope                            = each.value.scope
  role_definition_name             = each.value.role
  principal_id                     = module.workload_identity[0].principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

// MARK: private endpoints

locals {
  private_endpoints = var.private_endpoint == null ? {} : merge(
    var.private_endpoint.key_vault ? {
      vault = {
        name        = "pe-${local.names.key_vault}-vault"
        resource_id = module.key_vault.id
        zone_key    = "key_vault"
      }
    } : {},
    var.private_endpoint.service_bus ? {
      namespace = {
        name        = "pe-${local.names.service_bus}-namespace"
        resource_id = module.service_bus.namespace_id
        zone_key    = "service_bus"
      }
    } : {},
  )
}

module "private_endpoint" {
  source   = "../../basic/network/private_endpoint"
  for_each = local.private_endpoints

  name                 = each.value.name
  location             = var.location
  resource_group_name  = local.resource_group_name
  subnet_id            = var.private_endpoint.subnet_id
  target_resource_id   = each.value.resource_id
  subresource_name     = each.key
  private_dns_zone_ids = contains(keys(var.private_endpoint.private_dns_zone_ids), each.value.zone_key) ? [var.private_endpoint.private_dns_zone_ids[each.value.zone_key]] : []
  tags                 = local.tags
}
