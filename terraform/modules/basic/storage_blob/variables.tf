variable "remote_file_name" {
  type        = string
  description = "The name of the storage blob. Must be unique within the storage container."
}

variable "storage_container_id" {
  type        = string
  description = "ID of the storage container (output id of the storage_container module). Replaces storage_account_name and storage_container_name, removed in azurerm 5.0."
}

variable "storage_connection_string" {
  type        = string
  description = "Connection string of the storage account, used to generate the read SAS token."
  sensitive   = true
}

variable "type" {
  type        = string
  description = "The type of the storage blob: Append, Block or Page."
  default     = "Block"
}

variable "local_source" {
  type        = string
  description = "Absolute path to a local file to upload."
  default     = null
}

variable "content_type" {
  type        = string
  description = "Content type of the blob."
  default     = null
}

variable "sas_validity_hours" {
  type        = number
  description = "How long the generated SAS token is valid, in hours."
  default     = 8760
}

variable "sas_signed_version" {
  type        = string
  description = "Storage service version used to sign the SAS token."
  default     = "2022-11-02"
}
