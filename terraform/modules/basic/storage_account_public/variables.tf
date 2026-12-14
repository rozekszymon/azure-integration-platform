variable "location" {
  type        = string
  description = "A datacenter location in Azure."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "name" {
  type        = string
  description = "Name of the storage account"
}

variable "kind" {
  type        = string
  description = "Defines the kind to use for this storage account."
  default     = "StorageV2"
}

variable "tier" {
  type        = string
  description = "Defines the tier to use for this storage account."
  default     = "Standard"
}

variable "replication_type" {
  type        = string
  description = "Defines the type of replication to use for this storage account (LRS, ZRS, GRS, RAGRS, GZRS, RAGZRS)."
  default     = "GRS"
}

variable "allow_public_access" {
  type        = bool
  description = "Allow or disallow public access to all blobs or containers in the storage account."
  default     = false
}

variable "min_tls_version" {
  type        = string
  description = "The minimum supported TLS version for the storage account. Only TLS1_2 is accepted by azurerm 5.x."
  default     = "TLS1_2"
}

variable "nfsv3_enabled" {
  type        = bool
  description = "Is NFSv3 protocol enabled?"
  default     = false
}

variable "is_hns_enabled" {
  type        = bool
  description = "Is Hierarchical Namespace enabled?"
  default     = false
}

variable "enable_https_traffic_only" {
  type        = bool
  description = "Forces HTTPS when true"
  default     = true
}

variable "authentication_directory_type" {
  type        = string
  description = "Active Directory Authentification Service Used. Possible Values AADDS and AD"
  default     = null
}

variable "auto_delete_rules" {
  type = set(object({
    name                    = string,
    prefixes                = list(string), // Blob prefixes for fillering
    days_after_creation     = optional(number),
    days_after_access       = optional(number),
    days_after_modification = optional(number)
  }))

  description = "Describes the rules for auto deleting files after actions like creation, access of modification of a blob"
  default     = null
}

variable "cors_rules" {
  type = set(object({
    allowed_headers    = list(string),
    allowed_methods    = list(string),
    allowed_origins    = list(string),
    exposed_headers    = list(string),
    max_age_in_seconds = number
  }))
  description = "Describes the CORS rules for the storage account"
  default     = []
}

variable "static_website" {
  type = object({
    index_document = string,
    error_document = string
  })
  description = "Describes the static website configuration for the storage account"
  default     = null
}

variable "custom_domain" {
  type = object({
    name          = string,
    use_subdomain = optional(bool)
  })
  description = "Describes the custom domain configuration for the storage account"
  default     = null
}

variable "delete_retention_policy_days" {
  type        = number
  description = "Number of days to retain deleted blobs."
  default     = null
}

variable "loganalytics_diagnostic_setting" {
  type = object({
    workspace_id = string, // log analytics workspace ID
    blob = optional(object({
      categories       = optional(list(string)), // null list,means send all categories
      metrics          = optional(list(string)), // null list means send all metrics
      destination_type = optional(string),       // AzureDiagnostics or Dedicated
    })),
    queue = optional(object({
      categories       = optional(list(string)), // null list,means send all categories
      metrics          = optional(list(string)), // null list means send all metrics
      destination_type = optional(string),       // AzureDiagnostics or Dedicated
    })),
    table = optional(object({
      categories       = optional(list(string)), // null list,means send all categories
      metrics          = optional(list(string)), // null list means send all metrics
      destination_type = optional(string),       // AzureDiagnostics or Dedicated
    }))
    file = optional(object({
      categories       = optional(list(string)), // null list,means send all categories
      metrics          = optional(list(string)), // null list means send all metrics
      destination_type = optional(string),       // AzureDiagnostics or Dedicated
    }))
  })
  description = "Specifies the log categories that have to be sent to Log analytics."
  default     = null
}
variable "shared_access_key_enabled" {
  type        = bool
  description = "Allow Shared Key (account key / SAS) authorization. Off by default: callers use Entra ID and a data role. Only the Azure Files content share of Consumption (Y1) and Elastic Premium plans still needs it."
  default     = false
}

variable "public_network_access" {
  type        = string
  description = "Public network access: Enabled, Disabled or SecuredByPerimeter."
  default     = "Enabled"
}

variable "default_to_oauth_authentication" {
  type        = bool
  description = "Default to Entra ID authorization in the Azure portal."
  default     = true
}

variable "blob_versioning_enabled" {
  type        = bool
  description = "Enable blob versioning."
  default     = false
}

variable "container_delete_retention_policy_days" {
  type        = number
  description = "Number of days to retain deleted containers. Null disables it."
  default     = null
}

variable "network_rules" {
  type = object({
    default_action             = optional(string, "Deny")
    bypass                     = optional(list(string), ["AzureServices"])
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
  })
  description = "Storage firewall rules. Required when nfsv3_enabled is true (this replaces the old automatic lookup of the caller IP)."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to the storage account."
  default     = {}
}
