variable "location" {
  type        = string
  description = "A datacenter location in Azure."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "name" {
  type        = string
  description = "Specifies the name of the function app."
}

variable "dotnet_version" {
  type        = string
  description = "Shortcut for a .NET stack (e.g. \"10.0\"). Ignored when application_stack is set."
  default     = ""
}

variable "dotnet_isolated" {
  type        = bool
  description = "Specifies if it is isolated function app."
  default     = false
}

variable "service_plan_id" {
  type        = string
  description = "The ID of the Service Plan within which to create this Function App."
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "ID of a log analytics workspace (optional)."
  default     = null
}

variable "storage_account_name" {
  type        = string
  description = "The backend storage account name which will be used by this Function App (such as the dashboard, logs)."
}

variable "storage_account_access_key" {
  type        = string
  description = "The access key of the backend storage account. Not used when storage_uses_managed_identity is true."
  default     = null
  sensitive   = true
}

variable "app_settings" {
  type        = map(string)
  description = "App settings of the Function App."
  default     = {}
}

variable "runtime_version" {
  type        = string
  description = "The runtime version associated with the Function App."
  default     = "~4"
}

variable "always_on" {
  type        = bool
  description = "Should the Function App be loaded at all times?"
  default     = false
}

variable "connection_strings" {
  type = list(object({
    name  = string
    type  = string
    value = string
  }))
  description = "Connection strings for the function app."
  default     = []
}

variable "integration_subnet_id" {
  type        = string
  description = "Define the subnet in which the Function App runs."
  default     = null
}

variable "route_all_outbound_traffic" {
  type        = bool
  description = "Defines whether all outbound traffic of the Function App is routed."
  default     = false
}

variable "ip_restrictions" {
  type = list(object({
    ip_address                = optional(string),
    service_tag               = optional(string),
    virtual_network_subnet_id = optional(string),
    name                      = optional(string),
    priority                  = optional(number),
    action                    = optional(string),

    headers = optional(list(object({
      x_azure_fdid      = optional(list(string)),
      x_fd_health_probe = optional(list(string)),
      x_forwarded_for   = optional(list(string)),
      x_forwarded_host  = optional(list(string))
    })))
  }))
  description = "A List of objects representing ip restrictions."
  default     = []
}

variable "use_32_bit_worker" {
  type        = bool
  description = "Use a 32-bit worker process. Defaults to 64-bit, which is what current .NET and Python workers expect."
  default     = false
}

variable "app_scale_limit" {
  type        = number
  description = "The number of workers this function app can scale out to. Only applicable to apps on the Consumption and Premium plan."
  default     = 200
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
variable "application_stack" {
  type = object({
    dotnet_version              = optional(string)
    use_dotnet_isolated_runtime = optional(bool)
    python_version              = optional(string)
    node_version                = optional(string)
    java_version                = optional(string)
    powershell_core_version     = optional(string)
  })
  description = "Runtime stack. Set exactly one language version, e.g. { dotnet_version = \"10.0\", use_dotnet_isolated_runtime = true }."
  default     = null
}

variable "application_insights_connection_string" {
  type        = string
  description = "Application Insights connection string."
  default     = null
  sensitive   = true
}

variable "storage_uses_managed_identity" {
  type        = bool
  description = "Access the backend storage account with the managed identity instead of an access key (AzureWebJobsStorage__accountName). Give the identity Storage Blob Data Owner, plus Storage Queue and Table Data Contributor for queue triggers and diagnostic events."
  default     = false
}

variable "https_only" {
  type        = bool
  description = "Only allow HTTPS traffic."
  default     = true
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access to the Function App."
  default     = true
}

variable "minimum_tls_version" {
  type        = string
  description = "Minimum TLS version for inbound requests."
  default     = "1.2"
}

variable "basic_publishing_credentials_enabled" {
  type        = bool
  description = "Enable FTP and WebDeploy basic auth publishing credentials. Off by default; deploy with Entra ID instead."
  default     = false
}

variable "ip_restriction_default_action" {
  type        = string
  description = "Action for traffic that matches no ip_restriction rule: Allow or Deny. Traffic through a private endpoint is not subject to access restrictions, so Deny without rules closes only the public endpoint."
  default     = "Allow"

  validation {
    condition     = contains(["Allow", "Deny"], var.ip_restriction_default_action)
    error_message = "ip_restriction_default_action must be Allow or Deny."
  }
}

variable "scm_use_main_ip_restriction" {
  type        = bool
  description = "Apply the ip_restrictions and ip_restriction_default_action of the app to the SCM (Kudu) site too. Set to false to give the SCM site its own rules (scm_ip_restrictions), e.g. to allow only the deployment agent."
  default     = true
}

variable "scm_ip_restrictions" {
  type = list(object({
    ip_address                = optional(string),
    service_tag               = optional(string),
    virtual_network_subnet_id = optional(string),
    name                      = optional(string),
    priority                  = optional(number),
    action                    = optional(string),

    headers = optional(list(object({
      x_azure_fdid      = optional(list(string)),
      x_fd_health_probe = optional(list(string)),
      x_forwarded_for   = optional(list(string)),
      x_forwarded_host  = optional(list(string))
    })))
  }))
  description = "Access restrictions of the SCM (Kudu) site. Only used when scm_use_main_ip_restriction is false."
  default     = []
}

variable "scm_ip_restriction_default_action" {
  type        = string
  description = "Action for SCM traffic that matches no scm_ip_restrictions rule: Allow or Deny. Null uses ip_restriction_default_action."
  default     = null

  validation {
    condition     = var.scm_ip_restriction_default_action == null ? true : contains(["Allow", "Deny"], var.scm_ip_restriction_default_action)
    error_message = "scm_ip_restriction_default_action must be Allow or Deny."
  }
}

variable "key_vault_reference_identity_id" {
  type        = string
  description = "ID of the user-assigned identity used to resolve Key Vault references. Null uses the system-assigned identity."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to the Function App."
  default     = {}
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Send diagnostics to log_analytics_workspace_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log_analytics_workspace_id is set."
  default     = null
}

variable "vnet_integration_enabled" {
  type        = bool
  description = "Create the VNet integration for integration_subnet_id. Set to true when the subnet is created in the same apply. Null means: enabled when integration_subnet_id is set."
  default     = null
}
