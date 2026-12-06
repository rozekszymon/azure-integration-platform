variable "named_values" {
  type = list(object({
    name                = string,
    value               = optional(string),
    encrypt             = optional(bool, false), // Store the value as a secret in APIM. Does not hide it in the Terraform plan.
    key_vault_secret_id = optional(string),      // Versionless Key Vault secret ID; APIM's identity needs the Key Vault Secrets User role
    identity_client_id  = optional(string),      // Client ID of a user-assigned identity for Key Vault access; null uses the system-assigned identity
    tags                = optional(list(string))
  }))
  description = "List of named values to add to the api management instance."
}

variable "api_management_name" {
  type        = string
  description = "The name of the APIM instance where the named value should be."
}

variable "resource_group_name" {
  type        = string
  description = "The name of the resource group where the APIM is located."
}