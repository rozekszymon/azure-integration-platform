variable "location" {
  type        = string
  description = "A datacenter location in Azure."
}

variable "name" {
  type        = string
  description = "Name of the identity."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}


variable "tags" {
  type        = map(string)
  description = "Tags to apply to the identity."
  default     = {}
}
