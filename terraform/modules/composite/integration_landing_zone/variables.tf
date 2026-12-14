variable "workload" {
  type        = string
  description = "Short workload name used in resource names, e.g. \"integration\"."

  validation {
    condition     = can(regex("^[a-z0-9]{2,12}$", var.workload))
    error_message = "workload must be 2-12 lowercase letters or digits."
  }
}

variable "environment" {
  type        = string
  description = "Environment short name, e.g. dev, tst, acc, prd."

  validation {
    condition     = can(regex("^[a-z0-9]{1,5}$", var.environment))
    error_message = "environment must be 1-5 lowercase letters or digits."
  }
}

variable "location" {
  type        = string
  description = "Azure region, e.g. westeurope."
}

variable "location_short" {
  type        = string
  description = "Optional short region code in names, e.g. weu."
  default     = ""
}

variable "name_suffix" {
  type        = string
  description = "Optional suffix for globally unique names (Key Vault, Service Bus), e.g. \"01\" or a short random string."
  default     = ""
}

variable "name_overrides" {
  type        = map(string)
  description = "Override generated names. Keys: resource_group, log_analytics, application_insights, key_vault, service_bus, identity."
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Extra tags. workload, environment and managed_by are always added."
  default     = {}
}

variable "create_resource_group" {
  type        = bool
  description = "Create the resource group. Set to false to deploy into resource_group_name."
  default     = true
}

variable "resource_group_name" {
  type        = string
  description = "Existing resource group, used when create_resource_group is false."
  default     = null
}

variable "resource_group_delete_lock" {
  type        = bool
  description = "Put a CanNotDelete lock on the created resource group. Needs Microsoft.Authorization/locks/* (Owner or User Access Administrator): the pipeline identity of this repository (Contributor + conditioned RBAC Administrator) does not have it, so leave this false and let the subscription owner lock the group with scripts/setup/lock-resource-groups.sh (.ps1). A CanNotDelete lock also blocks deleting role assignments and resources in the group, so Terraform replacements fail while it is set."
  default     = false
}

variable "log_retention_in_days" {
  type        = number
  description = "Retention of Log Analytics and Application Insights."
  default     = 30
}

variable "log_daily_quota_gb" {
  type        = number
  description = "Daily ingestion cap of the workspace in GB (-1 = no cap)."
  default     = 5
}

variable "key_vault_purge_protection_enabled" {
  type        = bool
  description = "Enable purge protection on the Key Vault. On by default; turn it off only for test environments that are destroyed and recreated. Cannot be turned off again."
  default     = true
}

variable "key_vault_soft_delete_retention_days" {
  type        = number
  description = "Soft delete retention of the Key Vault (7-90), set once at creation."
  default     = 90
}

variable "key_vault_public_network_access_enabled" {
  type        = bool
  description = "Allow public network access to the Key Vault."
  default     = true
}

variable "key_vault_network_acls" {
  type = object({
    bypass                     = optional(string, "AzureServices")
    default_action             = optional(string, "Deny")
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
  })
  description = "Key Vault firewall. Null denies everything except trusted Azure services; add subnets or IPs to let them in."
  default     = null
}

variable "key_vault_administrators" {
  type        = list(string)
  description = "Object IDs of groups (never single users) that get \"Key Vault Secrets Officer\"."
  default     = []
}

variable "deployer_writes_secrets" {
  type        = bool
  description = "Give the identity running Terraform Key Vault Secrets Officer on the shared vault. Only when this Terraform writes secrets there; off by default."
  default     = false
}

variable "service_bus_sku" {
  type        = string
  description = "Service Bus SKU: Standard or Premium."
  default     = "Standard"
}

variable "service_bus_local_auth_enabled" {
  type        = bool
  description = "Allow SAS connection strings on Service Bus. Off by default: applications connect with managed identity and the exact data role on their topic or subscription."
  default     = false
}

variable "service_bus_queues" {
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
  description = "Queues keyed by name, same shape as the queues input of the service_bus_messaging composite."
  default     = {}
}

variable "service_bus_topics" {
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
  description = "Topics keyed by name, each with its subscriptions keyed by name, same shape as the topics input of the service_bus_messaging composite."
  default     = {}
}

variable "create_workload_identity" {
  type        = bool
  description = "Create a shared user-assigned identity for workloads that cannot use their own. It gets no data roles here: declare what it talks to with the connections module (the workload_identity output's principal_id), so it never holds Sender and Receiver on the whole namespace. Prefer one system-assigned identity per application."
  default     = false
}

variable "service_bus_public_network_access_enabled" {
  type        = bool
  description = "Allow public network access to the Service Bus namespace. Set to false when clients only use the private endpoint."
  default     = true
}

variable "service_bus_network_rule_set" {
  type = object({
    default_action           = optional(string, "Deny")
    trusted_services_allowed = optional(bool, true)
    ip_rules                 = optional(list(string), [])
    subnet_ids               = optional(list(string), []) // subnets with the Microsoft.ServiceBus service endpoint (Premium only)
  })
  description = "Service Bus firewall. With subnet_ids this is the service endpoint way of locking the namespace to your network."
  default     = null
}

variable "private_endpoint" {
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(map(string), {}) // service key => zone ID, e.g. the private_dns_zone_ids output of integration_network
    key_vault            = optional(bool, true)
    service_bus          = optional(bool, true) // needs the Premium SKU
  })
  description = "Create private endpoints for the shared Key Vault and the Service Bus namespace in subnet_id, with DNS records in the key_vault and service_bus zones. Null creates none."
  default     = null
}
