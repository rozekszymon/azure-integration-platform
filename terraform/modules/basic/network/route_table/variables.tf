variable "name" {
  type        = string
  description = "Name of the route table."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the route table."
}

variable "routes" {
  type = map(object({
    address_prefix         = string           // CIDR or service tag, e.g. 0.0.0.0/0
    next_hop_type          = string           // VirtualAppliance, VirtualNetworkGateway, VnetLocal, Internet or None
    next_hop_in_ip_address = optional(string) // private IP of the firewall / appliance, for VirtualAppliance
  }))
  description = "Routes keyed by route name."
  default     = {}

  validation {
    condition = alltrue([
      for route in values(var.routes) :
      contains(["VirtualAppliance", "VirtualNetworkGateway", "VnetLocal", "Internet", "None"], route.next_hop_type)
    ])
    error_message = "next_hop_type must be VirtualAppliance, VirtualNetworkGateway, VnetLocal, Internet or None."
  }
}

variable "bgp_route_propagation_enabled" {
  type        = bool
  description = "Accept routes learned from a VPN/ExpressRoute gateway. Set to false when all traffic must go through the firewall."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags for the route table."
  default     = {}
}
