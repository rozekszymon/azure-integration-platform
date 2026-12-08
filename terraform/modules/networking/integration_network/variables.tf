variable "name" {
  type        = string
  description = "Name of the virtual network, e.g. vnet-integration-dev-weu. Also the prefix of the NSG, route table and peering names."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the network. Created when create_resource_group is true."
}

variable "create_resource_group" {
  type        = bool
  description = "Create resource_group_name."
  default     = false
}

variable "address_space" {
  type        = list(string)
  description = "Address ranges of the virtual network. Plan them with the hub owner so they do not overlap with other spokes or on-premises."
}

variable "dns_servers" {
  type        = list(string)
  description = "Custom DNS servers, e.g. the inbound endpoint of a DNS Private Resolver in the hub. Empty uses Azure DNS."
  default     = []
}

variable "subnets" {
  type = map(object({
    address_prefixes                  = list(string)
    name                              = optional(string)            // null: snet-<key>
    service_endpoints                 = optional(list(string), [])  // e.g. ["Microsoft.ServiceBus", "Microsoft.Storage", "Microsoft.KeyVault"]
    delegation                        = optional(string)            // e.g. "Microsoft.Web/serverFarms" for Function App / Web App VNet integration
    private_endpoint_network_policies = optional(string, "Enabled") // let the NSG apply to private endpoints in the subnet
    default_outbound_access_enabled   = optional(bool)              // null keeps the Azure default
    network_security_group_enabled    = optional(bool, true)        // one NSG per subnet
    security_rules = optional(map(object({                          // rule name => rule, same shape as the network_security_group module
      priority                     = number
      direction                    = string
      access                       = optional(string, "Allow")
      protocol                     = optional(string, "Tcp")
      description                  = optional(string)
      source_port_ranges           = optional(list(string), ["*"])
      destination_port_ranges      = optional(list(string), ["*"])
      source_address_prefixes      = optional(list(string), ["*"])
      destination_address_prefixes = optional(list(string), ["*"])
    })), {})
    route_through_firewall = optional(bool, false) // attach the 0.0.0.0/0 -> firewall route table
  }))
  description = "Subnets keyed by a short role name (app, private-endpoints, apim, ...). Keys must be static."
}

variable "private_dns_zones" {
  type        = set(string)
  description = "Private DNS zones to create and link, by service: key_vault, service_bus, blob, queue, table, file, sites, cosmos_sql, cosmos_table, app_configuration, api_management. Leave empty when a central hub owns the zones."
  default     = []

  validation {
    condition = alltrue([for key in var.private_dns_zones : contains([
      "key_vault", "service_bus", "blob", "queue", "table", "file", "sites", "cosmos_sql", "cosmos_table", "app_configuration", "api_management",
    ], key)])
    error_message = "Unknown private DNS zone key. Use extra_private_dns_zones for other services."
  }
}

variable "extra_private_dns_zones" {
  type        = map(string)
  description = "More zones as key => zone name, e.g. { event_grid = \"privatelink.eventgrid.azure.net\" }."
  default     = {}
}

variable "private_dns_zone_virtual_network_links" {
  type        = map(string)
  description = "Extra VNets to link every zone to, as link name => VNet ID (e.g. { hub = <hub VNet ID> } when the hub resolves DNS for on-premises clients)."
  default     = {}
}

variable "firewall" {
  type = object({
    private_ip_address            = string
    bgp_route_propagation_enabled = optional(bool, false)
    extra_routes = optional(map(object({
      address_prefix         = string
      next_hop_type          = string
      next_hop_in_ip_address = optional(string)
    })), {})
  })
  description = "Send outbound traffic (0.0.0.0/0) of the subnets with route_through_firewall to this firewall or appliance in the hub. Null creates no route table."
  default     = null
}

variable "hub" {
  type = object({
    virtual_network_id     = string
    use_remote_gateways    = optional(bool, false) // use the hub VPN / ExpressRoute gateway
    create_reverse_peering = optional(bool, false) // also create hub -> spoke (same subscription, write access to the hub)
  })
  description = "Peer this network with a hub virtual network. Null skips peering."
  default     = null
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Send VNet and NSG diagnostics to this workspace. Null disables diagnostics."
  default     = null
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Set to true when log_analytics_workspace_id comes from a resource created in the same apply. Null means: enabled when the ID is set."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags for all resources."
  default     = {}
}
