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
//
// network_mode picks how the PaaS services are reached:
//   public             no virtual network (the default)
//   service_endpoints  integration_network with an app subnet (VNet integration + service endpoints);
//                      Service Bus (Premium), Key Vault and storage firewalls only allow that subnet
//   private_endpoints  integration_network with an app subnet and a private endpoint subnet + private DNS
//                      zones; Service Bus, Key Vault, storage and the apps get private endpoints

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

locals {
  networked         = var.network_mode != "public"
  service_endpoints = var.network_mode == "service_endpoints"
  private_endpoints = var.network_mode == "private_endpoints"

  // Both apps share one App Service plan, so they share one integration subnet (one plan per subnet).
  subnets = merge(
    {
      app = {
        address_prefixes  = [cidrsubnet(var.network_address_space, 4, 0)] // /26 from a /22
        delegation        = "Microsoft.Web/serverFarms"
        service_endpoints = local.service_endpoints ? ["Microsoft.ServiceBus", "Microsoft.Storage", "Microsoft.KeyVault"] : []
      }
    },
    local.private_endpoints ? {
      private-endpoints = {
        address_prefixes = [cidrsubnet(var.network_address_space, 4, 1)]
      }
    } : {},
  )

  app_subnet_id = local.networked ? module.network[0].subnet_ids["app"] : null

  // Same object for every app: private endpoint subnet + the zone IDs by service key.
  private_endpoint = local.private_endpoints ? {
    subnet_id            = module.network[0].subnet_ids["private-endpoints"]
    private_dns_zone_ids = module.network[0].private_dns_zone_ids
  } : null
}

// MARK: 0. network (optional)

module "network" {
  source = "../../modules/composite/networking/integration_network"
  count  = local.networked ? 1 : 0

  name                       = module.names.shared.virtual_network
  location                   = var.location
  resource_group_name        = module.landing_zone.resource_group_name
  address_space              = [var.network_address_space]
  subnets                    = local.subnets
  private_dns_zones          = local.private_endpoints ? ["key_vault", "service_bus", "blob", "queue", "table", "sites"] : []
  log_analytics_workspace_id = module.landing_zone.log_analytics_workspace_id
  diagnostics_enabled        = true
  tags                       = var.tags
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

  // Virtual network rules and private endpoints need Service Bus Premium.
  service_bus_sku                           = local.networked ? "Premium" : "Standard"
  service_bus_public_network_access_enabled = !local.private_endpoints
  service_bus_network_rule_set              = local.service_endpoints ? { subnet_ids = [local.app_subnet_id] } : null

  key_vault_public_network_access_enabled = !local.private_endpoints
  key_vault_network_acls                  = local.service_endpoints ? { virtual_network_subnet_ids = [local.app_subnet_id] } : null

  private_endpoint = local.private_endpoint
}

// MARK: 2. workload

module "workload" {
  source = "../../modules/composite/workload_base"

  location            = var.location
  environment         = var.environment
  resource_group_name = module.names.workload.resource_group
  service_plan_name   = module.names.workload.app_service_plan
  non_production_sku  = var.non_production_plan_sku
  tags                = var.tags
}

// MARK: 3. applications

module "publisher" {
  source = "../../modules/composite/function_app_stack"

  location                  = var.location
  create_resource_group     = true
  resource_group_name       = module.publisher_names.application.resource_group
  function_app_name         = module.publisher_names.application.function_app
  storage_account_name      = module.publisher_names.application.storage_account
  existing_service_plan_id  = module.workload.service_plan_id
  existing_service_plan_sku = module.workload.sku_name

  integration_subnet_id    = local.app_subnet_id
  vnet_integration_enabled = local.networked
  storage_network_rules    = local.networked ? { virtual_network_subnet_ids = local.service_endpoints ? [local.app_subnet_id] : [] } : null
  private_endpoint         = local.private_endpoint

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

  location                  = var.location
  create_resource_group     = true
  resource_group_name       = module.subscriber_names.application.resource_group
  function_app_name         = module.subscriber_names.application.function_app
  storage_account_name      = module.subscriber_names.application.storage_account
  existing_service_plan_id  = module.workload.service_plan_id
  existing_service_plan_sku = module.workload.sku_name
  storage_tables            = ["processedorders"]
  extra_storage_roles       = ["Storage Table Data Contributor"]

  integration_subnet_id    = local.app_subnet_id
  vnet_integration_enabled = local.networked
  storage_network_rules    = local.networked ? { virtual_network_subnet_ids = local.service_endpoints ? [local.app_subnet_id] : [] } : null
  // The dedicated vault stays reachable for the deployer, because Terraform writes the secret below
  // through the Key Vault data plane. Lock it too once the pipeline runs on an agent inside the network.
  private_endpoint = local.private_endpoint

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
