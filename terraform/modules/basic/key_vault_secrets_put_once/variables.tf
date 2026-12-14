variable "secrets" {
  type = list(object({
    secret_name     = string
    expiration_date = optional(string)
    content_type    = optional(string)
  }))
  description = "The secrets to create: names and metadata only. The values come from secret_values."
}

variable "secret_values" {
  type        = map(string)
  description = "Secret values by secret_name. Ephemeral and write-only: never stored in the plan file or the state, so pass them again at apply time."
  sensitive   = true
  ephemeral   = true
}

variable "value_version" {
  type        = number
  description = "Raise by one to write the values again (rotation through Terraform). Leave it to keep values set or rotated in Key Vault."
  default     = 1
}

variable "key_vault_id" {
  type        = string
  description = "ID of the key vault."
}
