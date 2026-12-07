// Service Bus namespace with its whole topology (queues, topics, subscriptions and filters) from one map.

locals {
  subscriptions = merge([
    for topic_name, topic in var.topics : {
      for subscription_name, subscription in topic.subscriptions :
      "${topic_name}/${subscription_name}" => merge(subscription, {
        topic_name = topic_name
        name       = subscription_name
      })
    }
  ]...)
}

module "namespace" {
  source = "../../basic/service_bus"

  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = var.sku
  capacity                      = var.capacity
  premium_messaging_partitions  = var.premium_messaging_partitions
  local_auth_enabled            = var.local_auth_enabled
  public_network_access_enabled = var.public_network_access_enabled
  network_rule_set              = var.network_rule_set
  minimum_tls_version           = var.minimum_tls_version
  log_analytics_workspace_id    = var.log_analytics_workspace_id
  diagnostics_enabled           = var.diagnostics_enabled
  tags                          = var.tags
}

module "queue" {
  source   = "../../basic/service_bus_queue"
  for_each = var.queues

  name                                 = each.key
  namespace_id                         = module.namespace.namespace_id
  max_delivery_count                   = each.value.max_delivery_count
  lock_duration                        = each.value.lock_duration
  default_message_ttl                  = each.value.default_message_ttl
  max_size_in_megabytes                = each.value.max_size_in_megabytes
  requires_session                     = each.value.requires_session
  requires_duplicate_detection         = each.value.requires_duplicate_detection
  dead_lettering_on_message_expiration = each.value.dead_lettering_on_message_expiration
  partitioning_enabled                 = each.value.partitioning_enabled
  forward_to                           = each.value.forward_to
  forward_dead_lettered_messages_to    = each.value.forward_dead_lettered_messages_to
}

module "topic" {
  source   = "../../basic/service_bus_topic"
  for_each = var.topics

  name                         = each.key
  namespace_id                 = module.namespace.namespace_id
  default_message_ttl          = each.value.default_message_ttl
  max_size_in_megabytes        = each.value.max_size_in_megabytes
  requires_duplicate_detection = each.value.requires_duplicate_detection
  enable_partitioning          = each.value.partitioning_enabled
  support_ordering             = each.value.support_ordering
}

module "subscription" {
  source   = "../../basic/service_bus_subscription"
  for_each = local.subscriptions

  name                                 = each.value.name
  topic_id                             = module.topic[each.value.topic_name].id
  max_delivery_count                   = each.value.max_delivery_count
  lock_duration                        = each.value.lock_duration
  requires_session                     = each.value.requires_session
  default_message_ttl                  = each.value.default_message_ttl
  dead_lettering_on_message_expiration = each.value.dead_lettering_on_message_expiration
  sql_filter_query                     = each.value.sql_filter_query
  correlation_filter                   = each.value.correlation_filter
  forward_to                           = each.value.forward_to
}
