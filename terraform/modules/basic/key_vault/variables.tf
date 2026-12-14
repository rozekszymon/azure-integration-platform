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
  description = "Name of the key vault."
}

variable "soft_delete_retention_days" {
  type        = number
  description = "Days a deleted vault or secret can be recovered (7-90). Set once at creation. Lower it only for short-lived test environments."
  default     = 90
}

variable "purge_protection_enabled" {
  type        = bool
  description = "Purge protection: nobody, not even the pipeline, can permanently delete the vault or its secrets before the retention ends. On by default; turn it off only for test environments that are destroyed and recreated with the same names. Cannot be turned off once on."
  default     = true
}

variable "enabled_for_template_deployment" {
  type        = bool
  description = "Let Azure Resource Manager read secrets during template deployments. Off by default: nothing in these modules deploys ARM templates that read secrets."
  default     = false
}

variable "sku" {
  type        = string
  description = "Name of the sku used for the key vault."
  default     = "standard"
}

variable "enable_rbac" {
  type        = bool
  description = "RBAC is required. Migrate access policies to role assignments before upgrading."
  default     = true
  nullable    = false
  validation {
    condition     = var.enable_rbac
    error_message = "Key Vault access policies are unsupported. Use Azure RBAC."
  }
}

variable "secret_readers" {
  type        = list(string)
  description = "Object IDs that get read access to secrets (Get, List). Uses the \"Key Vault Secrets User\" role."
  default     = []
}

variable "secret_administrators" {
  type        = list(string)
  description = "Object IDs that get full secret permissions. Uses the \"Key Vault Secrets Officer\" role. Do not include the deployer here when add_current_principal_as_administrator is true."
  default     = []
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "ID of a log analytics workspace (optional)."
  default     = null
}

variable "add_current_principal_as_administrator" {
  type        = bool
  description = "Give the identity running Terraform Key Vault Secrets Officer. Only when this Terraform writes secrets into the vault; off by default."
  default     = false
}

variable "current_principal_type" {
  type        = string
  description = "Principal type of the identity running Terraform, for its Secrets Officer assignment (RBAC). The pipelines sign in as a ServicePrincipal. For a local run, sign in as a member of a group and give the group the role through secret_administrators instead."
  default     = "ServicePrincipal"

  validation {
    condition     = contains(["Group", "ServicePrincipal"], var.current_principal_type)
    error_message = "current_principal_type must be Group or ServicePrincipal: roles go to groups and workload identities, never to single users (role catalogue)."
  }
}

variable "role_propagation_wait" {
  type        = string
  description = "How long to wait after the deployer's Key Vault Secrets Officer assignment is created, so a secret written right after it does not fail with 403 (Azure RBAC can take up to 10 minutes). A duration such as \"60s\" or \"2m\"."
  default     = "60s"
}

variable "secret_principal_type" {
  type        = string
  description = "Principal type of every ID in secret_readers and secret_administrators (RBAC). Give roles to groups, not to users: the role catalogue and the pipeline identity's condition only allow Group and ServicePrincipal."
  default     = "Group"
}
variable "public_network_access_enabled" {
  type        = bool
  description = "Whether the vault has a public endpoint at all. With true, set network_acls (default_action Deny) so only listed subnets and IPs get in."
  default     = true
}

variable "network_acls" {
  type = object({
    bypass                     = optional(string, "AzureServices")
    default_action             = optional(string, "Deny")
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
  })
  description = "Key Vault firewall requires Deny. Null uses the default trusted services bypass. Set bypass to None to disable it."
  default     = {}
  nullable    = false

  validation {
    condition     = var.network_acls.default_action == "Deny"
    error_message = "Key Vault requires default_action Deny. Configure specific IP rules, subnets or private endpoints."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to the Key Vault."
  default     = {}
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Send diagnostics to log_analytics_workspace_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log_analytics_workspace_id is set."
  default     = null
}
