variable "location" {
  type        = string
  description = "A datacenter location in Azure."
}

variable "name" {
  type        = string
  description = "Name of the service bus."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "sku" {
  type        = string
  description = "SKU of the Service Bus namespace: Basic, Standard or Premium. Topics need Standard or Premium."
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be Basic, Standard or Premium."
  }
}

variable "authorization_rule" {
  type = object({
    listen = bool
    send   = bool
    manage = bool
  })
  description = "Manages a ServiceBus Namespace authorization Rule within the ServiceBus."
  default     = null
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Specifies the ID of a Log Analytics Workspace where diagnostics data should be sent."
  default     = null
}
variable "capacity" {
  type        = number
  description = "Messaging units for the Premium SKU (1, 2, 4, 8 or 16). Ignored for other SKUs."
  default     = 1
}

variable "premium_messaging_partitions" {
  type        = number
  description = "Number of messaging partitions for the Premium SKU (1, 2 or 4). Ignored for other SKUs."
  default     = 1
}

variable "minimum_tls_version" {
  type        = string
  description = "Minimum TLS version: 1.2 or 1.3."
  default     = "1.2"
}

variable "local_auth_enabled" {
  type        = bool
  description = "Allow SAS (connection string) authentication. Set to false to force Entra ID / managed identity."
  default     = true
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Whether the namespace is reachable over the public network."
  default     = true
}

variable "identity_type" {
  type        = string
  description = "Managed identity type for the namespace: SystemAssigned, UserAssigned, \"SystemAssigned, UserAssigned\" or null for none."
  default     = null
}

variable "user_assigned_identity_ids" {
  type        = list(string)
  description = "User-assigned identity IDs, used when identity_type includes UserAssigned."
  default     = []
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to the namespace."
  default     = {}
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Send diagnostics to log_analytics_workspace_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log_analytics_workspace_id is set."
  default     = null
}

variable "network_rule_set" {
  type = object({
    default_action           = optional(string, "Deny")
    trusted_services_allowed = optional(bool, true)
    ip_rules                 = optional(list(string), [])
    subnet_ids               = optional(list(string), []) // subnets with the Microsoft.ServiceBus service endpoint (Premium only)
  })
  description = "Namespace firewall: allowed IP ranges and subnets. Null leaves the namespace open to all networks."
  default     = null
}
