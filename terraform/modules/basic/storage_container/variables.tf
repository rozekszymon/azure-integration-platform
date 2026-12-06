variable "storage_container_name" {
  type        = string
  description = "Name of the storage container."
}

variable "storage_account_id" {
  type        = string
  description = "Resource ID of the storage account. Replaces storage_account_name, which was removed in azurerm 5.0."
}

variable "storage_container_access_type" {
  type        = string
  description = "Access level of the container: private, blob or container."
  default     = "private"

  validation {
    condition     = contains(["private", "blob", "container"], var.storage_container_access_type)
    error_message = "storage_container_access_type must be private, blob or container."
  }
}

variable "metadata" {
  type        = map(string)
  description = "Metadata for the container. Keys must be lowercase."
  default     = {}
}
