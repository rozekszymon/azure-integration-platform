variable "location" {
  type        = string
  description = "A datacenter location in Azure."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "logic_app_name" {
  type        = string
  description = "Name of the Logic App (Consumption) workflow."
}

variable "arm_parameters" {
  type        = any
  description = "Parameter values for the ARM template."
  default     = {}
}

variable "templates_files" {
  type = object({
    bicep_path        = optional(string),
    arm_template_path = optional(string)
  })

  default = {
    bicep_path        = null
    arm_template_path = null
  }

  description = "Optional workflow definition: either a Bicep file (built with az bicep build) or an exported ARM template. Leave both null to create an empty workflow."

  validation {
    condition     = var.templates_files.bicep_path == null || var.templates_files.arm_template_path == null
    error_message = "Set at most one of bicep_path and arm_template_path."
  }
}

# it is neccessary for the creation of workflow.json localy using bicep
variable "module_dir" {
  type        = string
  description = "Module direcory"
  default     = "."
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Specifies the ID of a Log Analytics Workspace where diagnostics data should be sent."
  default     = null
}

variable "log_retention_days" {
  type        = number
  description = "Deprecated and unused: retention is configured on the Log Analytics workspace. Kept so existing callers do not break."
  default     = 30
}

variable "enabled" {
  type        = bool
  description = "If this workflow should be enabled by default or not, defaults to true"
  default     = true
}

variable "use_managed_identity" {
  type        = bool
  description = "Enable a system-assigned managed identity."
  default     = false
}

variable "user_assigned_identity_ids" {
  description = "List of user-assigned managed identity IDs"
  type        = list(string)
  default     = []
}

variable "trigger_oauth_policy_claims" {
  type        = map(string)
  description = "Claims validated by OAuth policy in HTTP trigger"
  default     = {}
}

variable "trigger_ip_address_range" {
  type        = set(string)
  description = "IP address range allowed to call HTTP trigger"
  default     = ["0.0.0.0/0"]
}
variable "tags" {
  type        = map(string)
  description = "Tags to apply to the workflow."
  default     = {}
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Send diagnostics to log_analytics_workspace_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log_analytics_workspace_id is set."
  default     = null
}
