resource "azurerm_servicebus_queue" "service_bus_queue" {
  name                                    = var.name
  namespace_id                            = var.namespace_id
  max_delivery_count                      = var.max_delivery_count
  lock_duration                           = var.lock_duration
  default_message_ttl                     = var.default_message_ttl
  max_size_in_megabytes                   = var.max_size_in_megabytes
  requires_session                        = var.requires_session
  requires_duplicate_detection            = var.requires_duplicate_detection
  duplicate_detection_history_time_window = var.duplicate_detection_history_time_window
  dead_lettering_on_message_expiration    = var.dead_lettering_on_message_expiration
  partitioning_enabled                    = var.partitioning_enabled
  batched_operations_enabled              = var.batched_operations_enabled
  forward_to                              = var.forward_to
  forward_dead_lettered_messages_to       = var.forward_dead_lettered_messages_to
}
