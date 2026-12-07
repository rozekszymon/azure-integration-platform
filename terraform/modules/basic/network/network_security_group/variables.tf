variable "name" {
  type        = string
  description = "Name of the network security group."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the network security group."
}

variable "security_rules" {
  type = map(object({
    priority                     = number // 100-4096, lower wins
    direction                    = string // Inbound or Outbound
    access                       = optional(string, "Allow")
    protocol                     = optional(string, "Tcp") // Tcp, Udp, Icmp, Esp, Ah or *
    description                  = optional(string)
    source_port_ranges           = optional(list(string), ["*"])
    destination_port_ranges      = optional(list(string), ["*"])
    source_address_prefixes      = optional(list(string), ["*"]) // CIDRs or service tags such as VirtualNetwork, AzureLoadBalancer, ApiManagement
    destination_address_prefixes = optional(list(string), ["*"])
  }))
  description = "Rules keyed by rule name. The default rules Azure adds (allow VNet and load balancer, deny the rest inbound) always apply after these."
  default     = {}

  validation {
    condition = alltrue([
      for rule in values(var.security_rules) :
      rule.priority >= 100 && rule.priority <= 4096 && contains(["Inbound", "Outbound"], rule.direction) && contains(["Allow", "Deny"], rule.access)
    ])
    error_message = "Each rule needs a priority between 100 and 4096, direction Inbound or Outbound and access Allow or Deny."
  }
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Send NSG event and rule counter logs to this workspace. Null disables diagnostics."
  default     = null
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Set to true when log_analytics_workspace_id comes from a resource created in the same apply. Null means: enabled when the ID is set."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags for the network security group."
  default     = {}
}
