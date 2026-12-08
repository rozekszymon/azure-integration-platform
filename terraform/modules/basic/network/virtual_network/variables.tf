variable "name" {
  type        = string
  description = "Name of the virtual network."
}

variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the virtual network."
}

variable "address_space" {
  type        = list(string)
  description = "Address ranges of the virtual network in CIDR notation, e.g. [\"10.10.0.0/22\"]. Must not overlap with peered networks."

  validation {
    condition     = length(var.address_space) > 0 && alltrue([for cidr in var.address_space : can(cidrhost(cidr, 0))])
    error_message = "address_space needs at least one valid CIDR range."
  }
}

variable "dns_servers" {
  type        = list(string)
  description = "Custom DNS servers, e.g. a DNS Private Resolver inbound endpoint or a firewall DNS proxy in the hub. Empty uses Azure DNS (168.63.129.16)."
  default     = []
}

variable "flow_timeout_in_minutes" {
  type        = number
  description = "Flow timeout for connection tracking (4-30 minutes). Null leaves it off."
  default     = null
}

variable "ddos_protection_plan" {
  type = object({
    id = string
  })
  description = "Attach a DDoS Network Protection plan. An object, so the plan can be created in the same apply."
  default     = null
}

variable "encryption_enforcement" {
  type        = string
  description = "Turn on virtual network encryption: AllowUnencrypted or DropUnencrypted. Null leaves encryption off."
  default     = null

  validation {
    condition     = var.encryption_enforcement == null || contains(["AllowUnencrypted", "DropUnencrypted"], coalesce(var.encryption_enforcement, "x"))
    error_message = "encryption_enforcement must be AllowUnencrypted, DropUnencrypted or null."
  }
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Send diagnostics to this Log Analytics workspace. Null disables diagnostics."
  default     = null
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Set to true when log_analytics_workspace_id comes from a resource created in the same apply. Null means: enabled when the ID is set."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags for the virtual network."
  default     = {}
}
