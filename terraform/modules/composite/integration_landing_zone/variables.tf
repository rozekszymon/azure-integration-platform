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
  description = "Put a CanNotDelete lock on the created resource group (recommended for production)."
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
  description = "Enable purge protection on the Key Vault. Cannot be turned off again."
  default     = false
}

variable "key_vault_soft_delete_retention_days" {
  type        = number
  description = "Soft delete retention of the Key Vault (7-90)."
  default     = 7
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
  description = "Optional Key Vault firewall."
  default     = null
}

variable "key_vault_administrators" {
  type        = list(string)
  description = "Object IDs (users or groups) that get \"Key Vault Secrets Officer\". The identity running Terraform is always added."
  default     = []
}

variable "service_bus_sku" {
  type        = string
  description = "Service Bus SKU: Standard or Premium."
  default     = "Standard"
}

variable "service_bus_local_auth_enabled" {
  type        = bool
  description = "Allow SAS connection strings on Service Bus. Set to false to force managed identity."
  default     = true
}

variable "service_bus_queues" {
  type        = any
  description = "Queues, same shape as the queues input of the service_bus_messaging composite."
  default     = {}
}

variable "service_bus_topics" {
  type        = any
  description = "Topics with subscriptions, same shape as the topics input of the service_bus_messaging composite."
  default     = {}
}

variable "create_workload_identity" {
  type        = bool
  description = "Create a shared user-assigned identity with Key Vault Secrets User, Service Bus Data Sender/Receiver and Monitoring Metrics Publisher."
  default     = true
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
