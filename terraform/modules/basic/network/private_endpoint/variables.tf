variable "name" {
  type        = string
  description = "Name of the private endpoint, e.g. pe-<resource>-<subresource>."
}

variable "location" {
  type        = string
  description = "Azure region. Must be the region of the virtual network, not necessarily of the target resource."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the private endpoint."
}

variable "subnet_id" {
  type        = string
  description = "Subnet the endpoint gets its private IP from. Use a dedicated private endpoint subnet."
}

variable "target_resource_id" {
  type        = string
  description = "ID of the resource to connect to (storage account, Key Vault, Service Bus namespace, Function App, ...)."
}

variable "subresource_name" {
  type        = string
  description = "Target sub-resource (group ID): blob, queue, table, file, vault, namespace, sites, Sql, Table, configurationStores, Gateway, ..."
}

variable "private_dns_zone_ids" {
  type        = list(string)
  description = "Private DNS zones that get the A record, e.g. the privatelink.blob.core.windows.net zone for blob. Empty skips the DNS zone group (manage DNS yourself)."
  default     = []
}

variable "network_interface_name" {
  type        = string
  description = "Name of the network interface Azure creates. Null uses <name>-nic."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags for the private endpoint."
  default     = {}
}
