variable "name" {
  type        = string
  description = "Name of the queue."
}

variable "namespace_id" {
  type        = string
  description = "ID of the Service Bus namespace."
}

variable "max_delivery_count" {
  type        = number
  description = "Number of delivery attempts before a message is dead-lettered."
  default     = 10
}

variable "lock_duration" {
  type        = string
  description = "Peek-lock duration (ISO 8601), max PT5M."
  default     = "PT1M"
}

variable "default_message_ttl" {
  type        = string
  description = "Default message time to live (ISO 8601)."
  default     = "P14D"
}

variable "max_size_in_megabytes" {
  type        = number
  description = "Maximum queue size in MB."
  default     = 1024
}

variable "requires_session" {
  type        = bool
  description = "Enable sessions (FIFO per session ID)."
  default     = false
}

variable "requires_duplicate_detection" {
  type        = bool
  description = "Enable duplicate detection."
  default     = false
}

variable "duplicate_detection_history_time_window" {
  type        = string
  description = "Duplicate detection window (ISO 8601)."
  default     = "PT10M"
}

variable "dead_lettering_on_message_expiration" {
  type        = bool
  description = "Move expired messages to the dead-letter queue."
  default     = true
}

variable "partitioning_enabled" {
  type        = bool
  description = "Partition the queue across message brokers."
  default     = false
}

variable "batched_operations_enabled" {
  type        = bool
  description = "Enable server-side batched operations."
  default     = true
}

variable "forward_to" {
  type        = string
  description = "Name of a queue or topic to auto-forward messages to."
  default     = null
}

variable "forward_dead_lettered_messages_to" {
  type        = string
  description = "Name of a queue or topic to forward dead-lettered messages to."
  default     = null
}
