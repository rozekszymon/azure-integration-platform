variable "named_values" {
  type = list(object({
    name                = string,
    value               = optional(string),
    encrypt             = optional(bool, false), // Legacy flag. Secret values require a Key Vault reference.
    key_vault_secret_id = optional(string),      // Versionless Key Vault secret ID; APIM's identity needs the Key Vault Secrets User role
    identity_client_id  = optional(string),      // Client ID of a user-assigned identity for Key Vault access; null uses the system-assigned identity
    tags                = optional(list(string))
  }))
  description = "List of named values to add to the api management instance."

  validation {
    condition = alltrue([for item in var.named_values :
      item.key_vault_secret_id == null ? (!item.encrypt && item.value != null) : (
        item.value == null && can(regex("^https://[^/]+/secrets/[A-Za-z0-9-]+$", item.key_vault_secret_id))
      )
    ])
    error_message = "Use value only for non-secret settings. For secrets supply only a versionless key_vault_secret_id."
  }
}

variable "api_management_name" {
  type        = string
  description = "The name of the APIM instance where the named value should be."
}

variable "resource_group_name" {
  type        = string
  description = "The name of the resource group where the APIM is located."
}
