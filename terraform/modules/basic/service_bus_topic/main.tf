resource "azurerm_servicebus_topic" "service_bus_topic" {
  name                                    = var.name
  namespace_id                            = var.namespace_id
  default_message_ttl                     = var.default_message_ttl
  max_size_in_megabytes                   = var.max_size_in_megabytes
  partitioning_enabled                    = var.enable_partitioning
  requires_duplicate_detection            = var.requires_duplicate_detection
  duplicate_detection_history_time_window = var.duplicate_detection_history_time_window
  batched_operations_enabled              = var.enable_batched_operations
  status                                  = var.status
  support_ordering                        = var.support_ordering
  auto_delete_on_idle                     = var.auto_delete_on_idle
  express_enabled                         = var.enable_express
}
