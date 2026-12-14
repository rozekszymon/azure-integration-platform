variable "subscription_id" {
  type        = string
  description = "Target subscription ID. Leave null to use ARM_SUBSCRIPTION_ID (set by the pipelines)."
  default     = null
}

variable "workload" {
  type        = string
  description = "Short workload name."
  default     = "orders"
}

variable "environment" {
  type        = string
  description = "Environment short name."
  default     = "dev"
}

variable "location" {
  type        = string
  description = "Azure region."
  default     = "westeurope"
}

variable "location_short" {
  type        = string
  description = "Short region code used in names."
  default     = "weu"
}

variable "name_suffix" {
  type        = string
  description = "Suffix that makes globally unique names unique, e.g. \"01\"."
  default     = "01"
}

variable "developer_group_object_ids" {
  type        = list(string)
  description = "Entra ID groups that get Key Vault Secrets Officer on the subscriber's Key Vault (typically only in dev)."
  default     = []
}

variable "create_resource_groups" {
  type        = bool
  description = "Create the resource groups in this deployment. False (default): the resource group vending pipeline (terraform/platform/resource_groups) created them with the same naming module, and the deployment identity has Contributor only on them, not on the subscription."
  default     = false
}

variable "key_vault_purge_protection_enabled" {
  type     = bool
  nullable = false
  validation {
    condition     = var.key_vault_purge_protection_enabled || contains(["dev", "tst"], var.environment)
    error_message = "Only dev and tst may disable Key Vault purge protection."
  }
  description = "Purge protection on both Key Vaults. Keep it on wherever the environment is not torn down and rebuilt with the same names (acc, prd); dev.tfvars turns it off."
  default     = true
}

variable "key_vault_soft_delete_retention_days" {
  type        = number
  description = "Days a deleted vault or secret can be recovered (7-90), set once at creation. 90 for acc and prd."
  default     = 90
}

variable "tags" {
  type        = map(string)
  description = "Extra tags."
  default     = {}
}

variable "network_mode" {
  type        = string
  description = "How apps reach Service Bus, Key Vault and storage: public, service_endpoints or private_endpoints. The last two add a virtual network and switch Service Bus to Premium."
  default     = "public"

  validation {
    condition     = contains(["public", "service_endpoints", "private_endpoints"], var.network_mode)
    error_message = "network_mode must be public, service_endpoints or private_endpoints."
  }
}

variable "network_address_space" {
  type        = string
  description = "Address space of the integration virtual network (a /22 gives room for 16 /26 subnets)."
  default     = "10.20.0.0/22"
}

variable "production_zone_redundant" {
  type        = bool
  description = "Spread the production plan (acc, prd) over availability zones with 3 instances. Set it before the first deployment of the environment: turning it on later replaces the plan."
  default     = false
}

variable "non_production_plan_sku" {
  type        = string
  description = "App Service plan SKU outside production. Both function apps share this plan; B1 (one vCPU) is too slow to restart two .NET apps during a deploy, so the example uses B2."
  default     = "B2"
}
