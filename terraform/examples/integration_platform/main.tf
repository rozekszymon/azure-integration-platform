// Example: an integration platform in three layers, the same split as a typical Bicep
// "shared / workload / application" setup:
//
//   1. shared       integration_landing_zone: monitoring, Service Bus with topics, Key Vault, identity
//   2. workload     workload_base: resource group + App Service plan sized per environment
//   3. application  function_app_stack (x2): a publisher that sends to a topic and a subscriber that
//                   owns a filtered subscription, each with least-privilege roles
//
// In real life each layer is usually its own root module (own state and pipeline); here they live
// together so the example can be planned in one go.

module "names" {
  source = "../../modules/basic/naming"

  workload       = var.workload
  environment    = var.environment
  location_short = var.location_short
  suffix         = var.name_suffix
}

module "publisher_names" {
  source = "../../modules/basic/naming"

  workload       = var.workload
  application    = "publisher"
  environment    = var.environment
  location_short = var.location_short
  suffix         = var.name_suffix
}

module "subscriber_names" {
  source = "../../modules/basic/naming"

  workload       = var.workload
  application    = "subscriber"
  environment    = var.environment
  location_short = var.location_short
  suffix         = var.name_suffix
}

// MARK: 1. shared

module "landing_zone" {
  source = "../../modules/composite/integration_landing_zone"

  workload       = "shared"
  environment    = var.environment
  location       = var.location
  location_short = var.location_short
  name_suffix    = var.name_suffix
  tags           = var.tags

  name_overrides = {
    resource_group = module.names.shared.resource_group
    log_analytics  = module.names.shared.log_analytics_workspace
    service_bus    = module.names.shared.service_bus_namespace
  }

  // The shared layer owns the topics; applications own their subscriptions.
  service_bus_topics = {
    orders = {}
  }
}

// MARK: 2. workload

module "workload" {
  source = "../../modules/composite/workload_base"

  location            = var.location
  environment         = var.environment
  resource_group_name = module.names.workload.resource_group
  service_plan_name   = module.names.workload.app_service_plan
  tags                = var.tags
}

// MARK: 3. applications

module "publisher" {
  source = "../../modules/composite/function_app_stack"

  location                 = var.location
  create_resource_group    = true
  resource_group_name      = module.publisher_names.application.resource_group
  function_app_name        = module.publisher_names.application.function_app
  storage_account_name     = module.publisher_names.application.storage_account
  existing_service_plan_id = module.workload.service_plan_id

  application_insights_name  = module.publisher_names.application.application_insights
  log_analytics_workspace_id = module.landing_zone.log_analytics_workspace_id
  diagnostics_enabled        = true

  key_vault = {
    id  = module.landing_zone.key_vault_id
    uri = module.landing_zone.key_vault_uri
  }

  service_bus = {
    namespace_id              = module.landing_zone.service_bus_namespace_id
    fully_qualified_namespace = module.landing_zone.service_bus_fully_qualified_namespace
    sender_topic_ids = {
      orders = module.landing_zone.service_bus_topic_ids["orders"]
    }
  }

  tags = var.tags
}

module "subscriber" {
  source = "../../modules/composite/function_app_stack"

  location                 = var.location
  create_resource_group    = true
  resource_group_name      = module.subscriber_names.application.resource_group
  function_app_name        = module.subscriber_names.application.function_app
  storage_account_name     = module.subscriber_names.application.storage_account
  existing_service_plan_id = module.workload.service_plan_id
  storage_tables           = ["processedorders"]
  extra_storage_roles      = ["Storage Table Data Contributor"]

  application_insights_name  = module.subscriber_names.application.application_insights
  log_analytics_workspace_id = module.landing_zone.log_analytics_workspace_id
  diagnostics_enabled        = true

  dedicated_key_vault = {
    name            = module.subscriber_names.application.key_vault
    secret_officers = var.developer_group_object_ids
  }

  key_vault_secrets = {
    "ExternalApi--ClientSecret" = var.external_api_client_secret
  }

  service_bus = {
    namespace_id              = module.landing_zone.service_bus_namespace_id
    fully_qualified_namespace = module.landing_zone.service_bus_fully_qualified_namespace
    subscriptions = {
      "orders-subscriber" = {
        topic_id           = module.landing_zone.service_bus_topic_ids["orders"]
        sql_filter_query   = "source = 'webshop'"
        max_delivery_count = 5
      }
    }
  }

  tags = var.tags
}
