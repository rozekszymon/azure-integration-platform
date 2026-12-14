variable "location" {
  type        = string
  description = "Azure region."
}

variable "environment" {
  type        = string
  description = "Environment id, compared with production_environments."
}

variable "resource_group_name" {
  type        = string
  description = "Name of the workload resource group (see the naming module: workload.resource_group)."
}

variable "create_resource_group" {
  type        = bool
  description = "Create the resource group. Set to false when the resource group vending pipeline (terraform/platform/resource_groups) creates it and this deployment only gets Contributor on it."
  default     = true
}

variable "service_plan_name" {
  type        = string
  description = "Name of the App Service plan (see the naming module: workload.app_service_plan)."
}

variable "os_type" {
  type        = string
  description = "Linux or Windows."
  default     = "Linux"
}

variable "production_environments" {
  type        = list(string)
  description = "Environments that get the production SKU and protections."
  default     = ["acc", "prd"]
}

variable "production_sku" {
  type        = string
  description = "Plan SKU for production-like environments."
  default     = "P1v3"
}

variable "non_production_sku" {
  type        = string
  description = "Plan SKU for the other environments."
  default     = "B1"
}

variable "production_zone_balancing" {
  type        = bool
  description = "Spread production instances over availability zones (Premium v2-v4 SKU in a region with zones). Turning it on for an existing plan makes azurerm replace the plan, so decide before the first deployment."
  default     = false
}

variable "production_zone_worker_count" {
  type        = number
  description = "Instances of a zone-balanced plan: at least 2, best a multiple of the region's zones (3 in most regions)."
  default     = 3

  validation {
    condition     = var.production_zone_worker_count >= 2
    error_message = "A zone-balanced plan needs at least 2 instances."
  }
}

variable "production_autoscaling" {
  type        = bool
  description = "Enable CPU-based autoscaling in production-like environments."
  default     = false
}

variable "autoscale_minimum" {
  type        = number
  description = "Minimum instances when autoscaling."
  default     = 1
}

variable "autoscale_maximum" {
  type        = number
  description = "Maximum instances when autoscaling."
  default     = 3
}

variable "lock_production" {
  type        = bool
  description = "Put a CanNotDelete lock on the resource group in production-like environments. Needs Microsoft.Authorization/locks/* (Owner or User Access Administrator): the pipeline identity of this repository (Contributor + conditioned RBAC Administrator) does not have it, so leave this false and let the subscription owner lock the group with scripts/setup/lock-resource-groups.sh (.ps1). A CanNotDelete lock also blocks deleting role assignments and resources in the group, so Terraform replacements fail while it is set."
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "Tags for all resources."
  default     = {}
}
