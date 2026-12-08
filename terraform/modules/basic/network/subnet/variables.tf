variable "name" {
  type        = string
  description = "Name of the subnet."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the virtual network."
}

variable "virtual_network_name" {
  type        = string
  description = "Name of the virtual network."
}

variable "address_prefixes" {
  type        = list(string)
  description = "Address ranges of the subnet in CIDR notation. Azure reserves 5 addresses in every subnet."

  validation {
    condition     = length(var.address_prefixes) > 0 && alltrue([for cidr in var.address_prefixes : can(cidrhost(cidr, 0))])
    error_message = "address_prefixes needs at least one valid CIDR range."
  }
}

variable "service_endpoints" {
  type        = list(string)
  description = "Service endpoints to turn on, e.g. [\"Microsoft.ServiceBus\", \"Microsoft.Storage\", \"Microsoft.KeyVault\"]. Traffic to those services then leaves the subnet with its private source address, so their firewalls can allow this subnet."
  default     = []
}

variable "delegation" {
  type = object({
    service_name = string                 // e.g. Microsoft.Web/serverFarms for App Service / Functions VNet integration
    actions      = optional(list(string)) // null uses the actions Azure adds for well-known services
  })
  description = "Delegate the subnet to one service, e.g. { service_name = \"Microsoft.Web/serverFarms\" } for regional VNet integration of Function Apps and Web Apps."
  default     = null
}

variable "private_endpoint_network_policies" {
  type        = string
  description = "Network policies for private endpoints in this subnet: Disabled, Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled. Enabled lets the subnet NSG and route table apply to private endpoint traffic."
  default     = "Enabled"

  validation {
    condition     = contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], var.private_endpoint_network_policies)
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled."
  }
}

variable "default_outbound_access_enabled" {
  type        = bool
  description = "Default outbound internet access for VMs in the subnet. Set to false for a private subnet (outbound then needs a NAT gateway, firewall or load balancer). Null keeps the Azure default."
  default     = null
}

variable "network_security_group" {
  type = object({
    id = string
  })
  description = "NSG to associate. An object, so the NSG can be created in the same apply."
  default     = null
}

variable "route_table" {
  type = object({
    id = string
  })
  description = "Route table to associate, e.g. one that sends 0.0.0.0/0 to a hub firewall."
  default     = null
}
