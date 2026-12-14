variable "remote_file_name" {
  type        = string
  description = "The name of the storage blob. Must be unique within the storage container."
}

variable "storage_container_id" {
  type        = string
  description = "ID of the storage container (output id of the storage_container module). Replaces storage_account_name and storage_container_name, removed in azurerm 5.0."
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
