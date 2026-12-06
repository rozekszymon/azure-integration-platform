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
  description = "Spread production instances over availability zones (needs a zone-capable SKU and region)."
  default     = false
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
  description = "Put a CanNotDelete lock on the resource group in production-like environments."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags for all resources."
  default     = {}
}
