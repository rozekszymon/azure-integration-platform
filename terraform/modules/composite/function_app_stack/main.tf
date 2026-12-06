// Application layer: one Linux Function App with everything it owns and everything it is allowed to use.
//
// Owns (optional parts in brackets): [resource group], storage account [+ tables], [App Service plan],
// [dedicated Key Vault + secrets], [dedicated Application Insights], system-assigned identity.
// Uses, with least-privilege role assignments: a Key Vault (Secrets User), Service Bus topics (Data Sender
// on each topic it publishes to) and its own topic subscriptions (Data Receiver on each subscription).
//
// Optional integrations are objects instead of plain IDs, so "is it set?" is known at plan time
// even when the IDs inside are only known after apply.

locals {
  resource_group_name = var.create_resource_group ? module.resource_group[0].name : var.resource_group_name
  service_plan_id     = var.service_plan_name != null ? module.service_plan[0].id : var.existing_service_plan_id

  use_key_vault = var.key_vault != null || var.dedicated_key_vault != null
  key_vault_id  = var.dedicated_key_vault != null ? module.key_vault[0].id : try(var.key_vault.id, null)
  key_vault_uri = var.dedicated_key_vault != null ? module.key_vault[0].uri : try(var.key_vault.uri, null)

  application_insights_connection_string = var.application_insights_name != null ? module.application_insights[0].connection_string : var.application_insights_connection_string

  service_bus_subscriptions = var.service_bus == null ? {} : var.service_bus.subscriptions
  // topic name => topic ID. Names come from sender_topics (existing topics) and the keys of
  // sender_topic_ids (topics created in the same apply), so for_each keys are known at plan time.
  service_bus_sender_topics = var.service_bus == null ? {} : merge(
    { for name in var.service_bus.sender_topics : name => "${var.service_bus.namespace_id}/topics/${name}" },
    var.service_bus.sender_topic_ids,
  )
  service_bus_namespace_roles = var.service_bus == null ? toset([]) : toset(var.service_bus.namespace_roles)

  app_settings = merge(
    {
      // Pipelines deploy the output of `dotnet publish`; without this, zip deploy on Linux runs an
      // Oryx build on it and fails with "Could not detect any platform in the source directory".
      "SCM_DO_BUILD_DURING_DEPLOYMENT" = "false"
      "ENABLE_ORYX_BUILD"              = "false"
    },
    var.service_bus == null ? {} : {
      // Identity-based Service Bus connection for triggers/bindings: Connection = "ServiceBusConnection".
      "ServiceBusConnection__fullyQualifiedNamespace" = var.service_bus.fully_qualified_namespace
    },
    local.use_key_vault ? {
      // Read by the .NET Azure Key Vault configuration provider; secrets named A--B map to A:B.
      "KeyVaultUri" = local.key_vault_uri
    } : {},
    length(var.storage_tables) == 0 ? {} : {
      "TableStorage__ServiceUri" = "https://${var.storage_account_name}.table.core.windows.net"
    },
    var.app_settings,
  )

  storage_roles = toset(concat(
    var.storage_uses_managed_identity ? ["Storage Blob Data Owner", "Storage Queue Data Contributor", "Storage Table Data Contributor"] : [],
    var.extra_storage_roles,
  ))
}

check "inputs" {

  assert {
    condition     = var.create_resource_group || var.resource_group_name != null
    error_message = "Set resource_group_name."
  }

  assert {
    condition     = var.key_vault == null || var.dedicated_key_vault == null
    error_message = "Set key_vault (existing) or dedicated_key_vault (create one), not both."
  }
}

module "resource_group" {
  source = "../../basic/resource_group"
  count  = var.create_resource_group ? 1 : 0

  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

module "storage_account" {
  source = "../../basic/storage_account_public"

  name                      = var.storage_account_name
  location                  = var.location
  resource_group_name       = local.resource_group_name
  replication_type          = var.storage_replication_type
  shared_access_key_enabled = !var.storage_uses_managed_identity || var.storage_shared_access_key_enabled
  tags                      = var.tags
}

resource "azurerm_storage_table" "table" {
  for_each = toset(var.storage_tables)

  name               = each.value
  storage_account_id = module.storage_account.id
}

module "service_plan" {
  source = "../../basic/service_plan"
  count  = var.service_plan_name != null ? 1 : 0 // decided by the name, which is known at plan time

  name                = var.service_plan_name
  location            = var.location
  resource_group_name = local.resource_group_name
  os_type             = "Linux"
  sku_name            = var.service_plan_sku
  tags                = var.tags
}

module "application_insights" {
  source = "../../basic/application_insights"
  count  = var.application_insights_name == null ? 0 : 1

  name                       = var.application_insights_name
  location                   = var.location
  resource_group_name        = local.resource_group_name
  log_analytics_workspace_id = var.log_analytics_workspace_id
  sampling_percentage        = 100
  tags                       = var.tags
}

module "key_vault" {
  source = "../../basic/key_vault"
  count  = var.dedicated_key_vault == null ? 0 : 1

  name                                   = var.dedicated_key_vault.name
  location                               = var.location
  resource_group_name                    = local.resource_group_name
  enable_rbac                            = true
  purge_protection_enabled               = var.dedicated_key_vault.purge_protection_enabled
  soft_delete_retention_days             = var.dedicated_key_vault.soft_delete_retention_days
  add_current_principal_as_administrator = true
  secret_administrators                  = var.dedicated_key_vault.secret_officers
  log_analytics_workspace_id             = var.log_analytics_workspace_id
  diagnostics_enabled                    = var.diagnostics_enabled
  tags                                   = var.tags
}

module "function_app" {
  source = "../../basic/function_app_linux"

  name                                   = var.function_app_name
  location                               = var.location
  resource_group_name                    = local.resource_group_name
  service_plan_id                        = local.service_plan_id
  storage_account_name                   = module.storage_account.name
  storage_account_access_key             = var.storage_uses_managed_identity ? null : module.storage_account.primary_access_key
  storage_uses_managed_identity          = var.storage_uses_managed_identity
  application_stack                      = var.application_stack
  application_insights_connection_string = local.application_insights_connection_string
  app_settings                           = local.app_settings
  always_on                              = var.always_on
  use_managed_identity                   = true
  user_assigned_identity_ids             = var.user_assigned_identity_ids
  integration_subnet_id                  = var.integration_subnet_id
  vnet_integration_enabled               = var.vnet_integration_enabled
  route_all_outbound_traffic             = var.vnet_integration_enabled == true || var.integration_subnet_id != null
  ip_restrictions                        = var.ip_restrictions
  ip_restriction_default_action          = length(var.ip_restrictions) > 0 ? "Deny" : "Allow"
  log_analytics_workspace_id             = var.log_analytics_workspace_id
  diagnostics_enabled                    = var.diagnostics_enabled
  tags                                   = var.tags
}

// MARK: Key Vault

resource "azurerm_role_assignment" "key_vault_secrets_user" {
  count = local.use_key_vault ? 1 : 0

  scope                            = local.key_vault_id
  role_definition_name             = "Key Vault Secrets User"
  principal_id                     = module.function_app.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

// Keys are the secret names only, so secret values never show up in the plan.
resource "azurerm_key_vault_secret" "secret" {
  for_each = nonsensitive(toset(keys(var.key_vault_secrets)))

  name         = each.value
  value        = var.key_vault_secrets[each.value]
  key_vault_id = local.key_vault_id

  // The dedicated vault grants the deployer "Key Vault Secrets Officer" first.
  depends_on = [module.key_vault]
}

// MARK: Service Bus

module "service_bus_subscription" {
  source   = "../../basic/service_bus_subscription"
  for_each = local.service_bus_subscriptions

  name                                      = each.key
  topic_id                                  = each.value.topic_id != null ? each.value.topic_id : "${var.service_bus.namespace_id}/topics/${each.value.topic_name}"
  sql_filter_query                          = each.value.sql_filter_query
  requires_session                          = each.value.requires_session
  max_delivery_count                        = each.value.max_delivery_count
  lock_duration                             = each.value.lock_duration
  dead_lettering_on_message_expiration      = each.value.dead_lettering_on_message_expiration
  dead_lettering_on_filter_evaluation_error = each.value.dead_lettering_on_filter_evaluation_error
  enable_batched_operations                 = each.value.batched_operations_enabled
}

resource "azurerm_role_assignment" "service_bus_receiver" {
  for_each = local.service_bus_subscriptions

  scope                            = module.service_bus_subscription[each.key].id
  role_definition_name             = "Azure Service Bus Data Receiver"
  principal_id                     = module.function_app.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "service_bus_sender" {
  for_each = local.service_bus_sender_topics

  scope                            = each.value
  role_definition_name             = "Azure Service Bus Data Sender"
  principal_id                     = module.function_app.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "service_bus_namespace" {
  for_each = local.service_bus_namespace_roles

  scope                            = var.service_bus.namespace_id
  role_definition_name             = each.value
  principal_id                     = module.function_app.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

// MARK: Storage

resource "azurerm_role_assignment" "storage" {
  for_each = local.storage_roles

  scope                            = module.storage_account.id
  role_definition_name             = each.value
  principal_id                     = module.function_app.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}
