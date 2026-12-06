variable "secret_name" {
  type        = string
  description = "Name of the secret to read."
}

variable "key_vault_id" {
  type        = string
  description = "ID of the Key Vault that holds the secret."
}
