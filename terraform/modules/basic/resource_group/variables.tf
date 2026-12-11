variable "location" {
  type        = string
  description = "A datacenter location in Azure."
}

variable "name" {
  type        = string
  description = "Name of the resource group."
}

variable "tags" {
  type        = map(string)
  description = "Optional tags for the resource group."
  default     = {}
}

variable "readonly" {
  type        = bool
  default     = false
  description = "Make all elements in this resource group read only. Example use: in production environments to avoid changes on purpose or by mistake. Creating the lock needs Microsoft.Authorization/locks/* (Owner or User Access Administrator)."
}

variable "cannotdelete" {
  type        = bool
  default     = false
  description = "Protect all elements in this resource group from deletion. Example use: in production environments to avoid deletes on purpose or by mistake. Creating the lock needs Microsoft.Authorization/locks/* (Owner or User Access Administrator), and the lock blocks deleting role assignments in the group."
}