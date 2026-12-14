variable "name" {
  type        = string
  description = "Subscription id (name) in API Management."
}

variable "display_name" {
  type        = string
  description = "Display name. Defaults to name."
  default     = null
}

variable "api_management_name" {
  type        = string
  description = "Name of the API Management service."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the API Management service."
}

variable "product_name" {
  type        = string
  description = "Product id to scope the subscription to. Required: an all-APIs key is not allowed."

  validation {
    condition     = var.product_name != null && var.product_name != ""
    error_message = "Scope the subscription to one product."
  }
}

variable "state" {
  type        = string
  description = "active, suspended, submitted, rejected, cancelled or expired."
  default     = "active"
}

variable "allow_tracing" {
  type        = bool
  description = "Allow request tracing with this subscription key. Keep false outside development."
  default     = false
}

variable "key_vault_secret" {
  type = object({
    key_vault_id = string
    name         = string // e.g. "ErpApi--Headers--Ocp-Apim-Subscription-Key" for .NET configuration
  })
  description = "Store the primary key as this Key Vault secret. Null skips it."
  default     = null
}
