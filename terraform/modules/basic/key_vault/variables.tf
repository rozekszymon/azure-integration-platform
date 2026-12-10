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
  description = "The number of days items should be retained after soft delete."
  default     = 7
}

variable "purge_protection_enabled" {
  type        = bool
  description = "Enables purge protection for key vault. Cannot be undone!"
  default     = false
}

variable "enabled_for_template_deployment" {
  type        = bool
  description = "Specifies whether Azure Resource Manager is permitted to retrieve secrets from the key vault."
  default     = true
}

variable "sku" {
  type        = string
  description = "Name of the sku used for the key vault."
  default     = "standard"
}

variable "enable_rbac" {
  type        = bool
  description = "Use the Azure RBAC permission model (recommended by Microsoft). false falls back to access policies, which the role catalogue and the pipeline identity's condition cannot limit."
  default     = true
}

variable "secret_readers" {
  type        = list(string)
  description = "Object IDs that get read access to secrets (Get, List). Uses access policies, or the \"Key Vault Secrets User\" role when RBAC is enabled."
  default     = []
}

variable "secret_administrators" {
  type        = list(string)
  description = "Object IDs that get full secret permissions. Uses access policies, or the \"Key Vault Secrets Officer\" role when RBAC is enabled. Do not include the deployer here when add_current_principal_as_administrator is true."
  default     = []
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "ID of a log analytics workspace (optional)."
  default     = null
}

variable "add_current_principal_as_administrator" {
  type        = bool
  description = "Add the identity running Terraform as a secret administrator."
  default     = true
}

variable "current_principal_type" {
  type        = string
  description = "Principal type of the identity running Terraform, for its Secrets Officer assignment (RBAC). The pipelines sign in as a ServicePrincipal."
  default     = "ServicePrincipal"

  validation {
    condition     = contains(["Group", "ServicePrincipal", "User"], var.current_principal_type)
    error_message = "current_principal_type must be Group, ServicePrincipal or User."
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
  description = "Whether public network access is allowed for this Key Vault."
  default     = true
}

variable "network_acls" {
  type = object({
    bypass                     = optional(string, "AzureServices")
    default_action             = optional(string, "Deny")
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
  })
  description = "Optional network ACLs for the Key Vault. Leave null to keep the firewall open."
  default     = null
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
