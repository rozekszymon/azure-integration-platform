variable "subscription_id" {
  type        = string
  description = "Target subscription ID. Leave null to use ARM_SUBSCRIPTION_ID (set by the pipelines)."
  default     = null
}

variable "workload" {
  type        = string
  description = "Short workload name."
  default     = "orders"
}

variable "environment" {
  type        = string
  description = "Environment short name."
  default     = "dev"
}

variable "location" {
  type        = string
  description = "Azure region."
  default     = "westeurope"
}

variable "location_short" {
  type        = string
  description = "Short region code used in names."
  default     = "weu"
}

variable "name_suffix" {
  type        = string
  description = "Suffix that makes globally unique names unique, e.g. \"01\"."
  default     = "01"
}

variable "developer_group_object_ids" {
  type        = list(string)
  description = "Entra ID groups that get Key Vault Secrets Officer on the subscriber's Key Vault (typically only in dev)."
  default     = []
}

variable "external_api_client_secret" {
  type        = string
  description = "Example secret written into the subscriber's Key Vault."
  default     = "change-me"
  sensitive   = true
}

variable "tags" {
  type        = map(string)
  description = "Extra tags."
  default     = {}
}
