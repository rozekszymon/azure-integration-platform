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
  description = "The name of the API management service."
}

variable "sku" {
  type        = string
  description = "Specifies the API managment pricing model."
  default     = "Developer_1"
}

variable "publisher_name" {
  type        = string
  description = "The name of publisher/company."
}

variable "publisher_email" {
  type        = string
  description = "The email of publisher/company."
}

variable "allowed_tenants" {
  type        = list(string)
  description = "List of allowed AAD tenants."
}

variable "owners" {
  type        = list(string)
  description = "List of AAD object IDs to set as API management owners."
  default     = []
}

variable "redirect_uris" {
  type        = list(string)
  description = "List of additional redirect URIs for authenticating with the developer portal."
  default     = []
}

variable "virtual_network_type" {
  type        = string
  description = "Virtual network type: None, External or Internal. Null means no VNet integration."
  default     = null
}

variable "subnet_id" {
  type        = string
  description = "The ID of the subnet from which private IP addresses will be allocated for the Private Endpoint."
  default     = null
}

variable "api_management_logger_settings" {
  type = object({
    name                    = string,
    application_insights_id = string,
    connection_string       = optional(string),
    instrumentation_key     = optional(string)
  })
  description = "Api Management Logger Settings, specifies to what application insights to forward the Log data, if null the resource will not be created "
  default     = null
}

variable "diagnostic_settings" {
  type = object({
    sampling_percentage          = number,
    always_log_errors            = bool,
    log_client_ip                = bool,
    verbosity                    = string, # possible values: verbose, information, error
    http_correlation_protocol    = string, # possible values: None, Legacy, W3C
    headers_to_log_request       = list(string),
    headers_to_log_response      = list(string),
    frontend_request_body_bytes  = optional(number, 32),
    frontend_response_body_bytes = optional(number, 32),
    backend_request_body_bytes   = optional(number, 32),
    backend_response_body_bytes  = optional(number, 32)
  })
  description = "Settings for api management diagnostic, api-management-diagnostic will be created only if api_management_logger_settings have been provided. "
  default = {
    sampling_percentage          = 5.0,
    always_log_errors            = true,
    log_client_ip                = true,
    verbosity                    = "verbose", # possible values: verbose, information, error
    http_correlation_protocol    = "W3C",
    headers_to_log_request       = ["content-type", "accept", "origin"],
    headers_to_log_response      = ["content-type", "content-length", "origin"],
    frontend_request_body_bytes  = 32,
    frontend_response_body_bytes = 32,
    backend_request_body_bytes   = 32,
    backend_response_body_bytes  = 32
  }
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "The ID of a Log Analytics workspace (optional) for capturing additional diagnostics logs and metrics."
  default     = null
}

variable "public_ip_address_id" {
  type        = string
  description = "ID of a standard SKU IPv4 Public IP."
  default     = null
}

variable "xml_content" {
  type        = string
  description = "The XML content for applying an APIM policy globally."
  default     = null
}

variable "signin_tenant" {
  type        = string
  description = "The signin tenant to use for registering AAD users in the developer portal"
  default     = null
}
variable "tags" {
  type        = map(string)
  description = "Tags to apply to the API Management service."
  default     = {}
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Send diagnostics to log_analytics_workspace_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log_analytics_workspace_id is set."
  default     = null
}
