variable "name" {
  type        = string
  description = "Name of the Service Bus namespace (globally unique)."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the namespace."
}

variable "sku" {
  type        = string
  description = "Basic, Standard or Premium. Topics need Standard or Premium."
  default     = "Standard"
}

variable "capacity" {
  type        = number
  description = "Messaging units for Premium."
  default     = 1
}

variable "premium_messaging_partitions" {
  type        = number
  description = "Messaging partitions for Premium."
  default     = 1
}

variable "local_auth_enabled" {
  type        = bool
  description = "Allow SAS / connection string auth. Off by default: clients use managed identity and the exact data role on the entity."
  default     = false
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access."
  default     = true
}

variable "minimum_tls_version" {
  type        = string
  description = "Minimum TLS version."
  default     = "1.2"
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Send namespace diagnostics to this Log Analytics workspace. Null disables diagnostics."
  default     = null
}

variable "queues" {
  type = map(object({
    max_delivery_count                   = optional(number, 10)
    lock_duration                        = optional(string, "PT1M")
    default_message_ttl                  = optional(string, "P14D")
    max_size_in_megabytes                = optional(number, 1024)
    requires_session                     = optional(bool, false)
    requires_duplicate_detection         = optional(bool, false)
    dead_lettering_on_message_expiration = optional(bool, true)
    partitioning_enabled                 = optional(bool, false)
    forward_to                           = optional(string)
    forward_dead_lettered_messages_to    = optional(string)
  }))
  description = "Queues keyed by name."
  default     = {}
}

variable "topics" {
  type = map(object({
    default_message_ttl          = optional(string, "P14D")
    max_size_in_megabytes        = optional(number, 1024)
    requires_duplicate_detection = optional(bool, false)
    partitioning_enabled         = optional(bool, false)
    support_ordering             = optional(bool, true)

    subscriptions = optional(map(object({
      max_delivery_count                   = optional(number, 10)
      lock_duration                        = optional(string, "PT1M")
      requires_session                     = optional(bool, false)
      default_message_ttl                  = optional(string, "P14D")
      dead_lettering_on_message_expiration = optional(bool, true)
      sql_filter_query                     = optional(string)
      correlation_filter = optional(object({
        id                  = optional(string)
        label               = optional(string)
        content_type        = optional(string)
        message_id          = optional(string)
        reply_to            = optional(string)
        reply_to_session_id = optional(string)
        session_id          = optional(string)
        to                  = optional(string)
        properties          = optional(map(string))
      }))
      forward_to = optional(string)
    })), {})
  }))
  description = "Topics keyed by name, each with its subscriptions keyed by name. A subscription without a filter gets a catch-all 1=1 rule."
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Tags for the namespace."
  default     = {}
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Set to true when log_analytics_workspace_id comes from a resource created in the same apply. Null means: enabled when the ID is set."
  default     = null
}

variable "network_rule_set" {
  type = object({
    default_action           = optional(string, "Deny")
    trusted_services_allowed = optional(bool, true)
    ip_rules                 = optional(list(string), [])
    subnet_ids               = optional(list(string), [])
  })
  description = "Namespace firewall (IP ranges and service endpoint subnets, the latter Premium only). Null leaves it open."
  default     = null
}
