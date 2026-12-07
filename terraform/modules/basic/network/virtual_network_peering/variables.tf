variable "name" {
  type        = string
  description = "Name of the peering, e.g. peer-<local>-to-<remote>."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the local virtual network."
}

variable "virtual_network_name" {
  type        = string
  description = "Name of the local virtual network."
}

variable "remote_virtual_network_id" {
  type        = string
  description = "ID of the remote virtual network. It may live in another subscription of the same or another tenant."
}

variable "allow_virtual_network_access" {
  type        = bool
  description = "Let resources in the two networks reach each other."
  default     = true
}

variable "allow_forwarded_traffic" {
  type        = bool
  description = "Accept traffic that a network virtual appliance (e.g. a hub firewall) forwards from outside the remote network."
  default     = true
}

variable "allow_gateway_transit" {
  type        = bool
  description = "Hub side: let the remote network use this network's VPN/ExpressRoute gateway."
  default     = false
}

variable "use_remote_gateways" {
  type        = bool
  description = "Spoke side: use the remote (hub) gateway. The hub side must set allow_gateway_transit."
  default     = false
}
