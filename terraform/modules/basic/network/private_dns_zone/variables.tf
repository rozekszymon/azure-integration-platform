variable "name" {
  type        = string
  description = "Zone name, e.g. privatelink.vaultcore.azure.net. Use the zone names from the Microsoft list of private endpoint DNS zones."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the zone. Private DNS zones are global resources."
}

variable "virtual_network_links" {
  type = map(object({
    virtual_network_id   = string
    registration_enabled = optional(bool, false)       // auto-register VM records; leave false for privatelink zones
    resolution_policy    = optional(string, "Default") // NxDomainRedirectAsInternet falls back to public DNS for names without a record
  }))
  description = "Virtual network links keyed by link name. Keys must be known at plan time (use static names such as \"spoke\" or \"hub\")."
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Tags for the zone and its links."
  default     = {}
}
