variable "resource_group_name" {
  type        = string
  description = "Name of the resource group."
}

variable "api_management_name" {
  type        = string
  description = "The name of the API management service."
}

variable "api_settings" {
  type = object({
    name                  = string,
    description           = optional(string),
    service_url           = string,
    revision              = string,
    basepath              = string,
    subscription_required = optional(bool, false),
    openapi_file_path     = optional(string),
    wsdl_file_path        = optional(string)
  })
  description = "Settings to use for this API. Either openapi_file_path or wsdl_file_path must be set. subscription_required defaults to false: callers authenticate with OAuth 2.0, not with a subscription key."
}

variable "tenant_id" {
  type        = string
  description = "Microsoft Entra tenant ID whose tokens the API accepts."
}

variable "application_name" {
  type        = string
  description = "Display name of the API's app registration, e.g. \"Orders API (dev)\"."
}

variable "app_api_endpoint" {
  type        = string
  description = "Name in the application ID URI api://<name>. Defaults to the API name."
  default     = null
}

variable "identifier_uri" {
  type        = string
  description = "Full application ID URI, overrides api://<app_api_endpoint> (e.g. api://<tenant-id>/orders or a verified domain)."
  default     = null
}

variable "app_roles" {
  type = map(object({
    display_name         = string
    description          = string
    allowed_member_types = optional(list(string), ["Application"])
  }))
  description = "App roles of the API by value, e.g. { \"Orders.Read\" = {...}, \"Orders.Write\" = {...} }. Callers get only the roles they need; operations require their exact role. allowed_member_types: Application (daemons, managed identities) and/or User."

  validation {
    condition     = length(var.app_roles) > 0 && alltrue([for k in keys(var.app_roles) : can(regex("^[A-Za-z][A-Za-z0-9]*\\.[A-Za-z][A-Za-z0-9.]*$", k))])
    error_message = "Define at least one app role, named <Resource>.<Permission>, e.g. Orders.Read."
  }

  validation {
    condition     = alltrue([for r in values(var.app_roles) : length(r.allowed_member_types) > 0 && length(setsubtract(r.allowed_member_types, ["Application", "User"])) == 0])
    error_message = "allowed_member_types may only contain Application and User."
  }
}

variable "callers" {
  type = map(object({
    principal_object_id = string
    roles               = list(string)
  }))
  description = "Who may call the API and with which roles, e.g. { publisher = { principal_object_id = <managed identity>, roles = [\"Orders.Write\"] } }. Principals are service principals, managed identities or groups (no single users)."
  default     = {}

  validation {
    condition     = alltrue([for c in values(var.callers) : length(c.roles) > 0 && length(setsubtract(c.roles, keys(var.app_roles))) == 0])
    error_message = "Every caller needs at least one role, and only roles defined in app_roles."
  }
}

variable "allowed_client_application_ids" {
  type        = list(string)
  description = "Optional allow-list of client application IDs (azp/appid claim). Empty accepts any client that holds a role."
  default     = []
}

variable "owners" {
  type        = list(string)
  description = "Object IDs of extra owners of the app registration."
  default     = []
}

variable "wsdl_selector" {
  type = object({
    service_name  = string,
    endpoint_name = string
  })
  description = "A selector for the wsdl file when only part of the document should be used"
  default     = null
}

variable "api_management_logger_id" {
  type        = string
  description = "The Id of the API management Logger"
  default     = null
}

variable "api_diagnostic_settings" {
  type = object({
    sampling_percentage       = number,
    always_log_errors         = bool,
    log_client_ip             = bool,
    verbosity                 = string, # possible values: verbose, information, error
    http_correlation_protocol = string, # possible values: None, Legacy, W3C,
    headers_to_log_request    = list(string),
    headers_to_log_response   = list(string)
  })

  description = "Settings for api diagnostics, If not needed just provide a null value. Only created when api_management_logger_id is set. Authorization is never allowed in the logged headers."

  default = {
    sampling_percentage       = 5.0,
    always_log_errors         = true,
    log_client_ip             = true,
    verbosity                 = "information",
    http_correlation_protocol = "W3C"
    headers_to_log_request    = ["content-type", "accept", "origin"],
    headers_to_log_response   = ["content-type", "content-length", "origin"]
  }

  validation {
    condition = var.api_diagnostic_settings == null ? true : !contains(
      [for h in concat(var.api_diagnostic_settings.headers_to_log_request, var.api_diagnostic_settings.headers_to_log_response) : lower(h)],
      "authorization"
    ) && !contains([for h in var.api_diagnostic_settings.headers_to_log_request : lower(h)], "ocp-apim-subscription-key")
    error_message = "Never log the Authorization or Ocp-Apim-Subscription-Key header."
  }
}

#######################################################
##########      Backend authentication       ##########
#######################################################

variable "backend_type" {
  type        = string
  description = "How API Management authenticates to the backend: managed-identity (default, no secret), public, or for third-party backends basic-auth, body-auth, oauth, api-token, which read their secrets from Key Vault-backed named values."
  default     = "managed-identity"

  validation {
    condition     = contains(["public", "basic-auth", "managed-identity", "body-auth", "oauth", "api-token"], var.backend_type)
    error_message = "backend_type must be managed-identity, public, basic-auth, body-auth, oauth or api-token."
  }
}

variable "managed_identity_resource" {
  type        = string
  description = "Application ID URI of the backend for backend_type managed-identity, e.g. api://orders-backend. The backend validates the token and its role."
  default     = null
}

variable "basic_auth_settings" {
  type = object({
    username_named_value = string,
    password_named_value = string,
  })
  description = "Named values (Key Vault-backed, see api_management_named_values) holding the backend's basic auth user name and password."
  default     = null
}

variable "body_auth_settings" {
  type = object({
    username_key         = string,
    password_key         = string,
    username_named_value = string,
    password_named_value = string,
  })
  description = "Body keys and Key Vault-backed named values for body authentication."
  default     = null
}

variable "soap_body_key" {
  type        = string
  description = "The key used to prepend a json object in the body: {key: {object}} to transform for SOAP api as REST"
  default     = null
}

variable "soap_pass_through" {
  type        = bool
  description = "Pass SOAP requests through unchanged (api_type = soap). false imports the WSDL as a SOAP-to-REST API (api_type = http)"
  default     = false
}

variable "oauth_settings" {
  type = object({
    tenant_id                 = string, // value or {{named_value}}
    scope                     = string, // value or {{named_value}}
    client_id                 = string, // value or {{named_value}}
    client_secret_named_value = string, // Key Vault-backed named value
  })
  description = "Client credentials for a third-party OAuth backend. The secret comes from a Key Vault-backed named value. For Entra-protected backends use managed-identity instead."
  default     = null
}

variable "api_token_settings" {
  type = object({
    prefix            = optional(string), // e.g. Bearer or ApiToken
    token_named_value = string            // Key Vault-backed named value
  })
  description = "Static token for a third-party backend, read from a Key Vault-backed named value."
  default     = null
}

variable "custom_xml_policy_append" {
  type        = string
  description = "Additional xml policies to add to the policy"
  default     = null
}

variable "custom_xml_policy_prepend" {
  type        = string
  description = "Additional xml policies to add before token validation (e.g. rate-limit-by-key, CORS)"
  default     = null
}

variable "custom_outbound_policy" {
  type        = string
  description = "Additional outbound xml policies"
  default     = null
}

variable "custom_backend_policy" {
  type        = string
  description = "Additional backend xml policies"
  default     = null
}
