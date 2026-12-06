variable "workload" {
  type        = string
  description = "Workload (product) name, e.g. \"crm\" or \"erp\"."

  validation {
    condition     = can(regex("^[a-z0-9]{2,10}$", var.workload))
    error_message = "workload must be 2-10 lowercase letters or digits."
  }
}

variable "environment" {
  type        = string
  description = "Environment id, e.g. dev, tst, acc, prd."

  validation {
    condition     = can(regex("^[a-z0-9]{1,4}$", var.environment))
    error_message = "environment must be 1-4 lowercase letters or digits."
  }
}

variable "application" {
  type        = string
  description = "Application within the workload, e.g. \"publisher\", \"subscriber\" or \"systemapi\". Null returns no application names."
  default     = null

  validation {
    condition     = var.application == null || can(regex("^[a-z0-9]{2,12}$", var.application))
    error_message = "application must be 2-12 lowercase letters or digits."
  }
}

variable "shared_name" {
  type        = string
  description = "Name of the shared platform layer used in shared resource names."
  default     = "shared"
}

variable "location_short" {
  type        = string
  description = "Optional short region code, e.g. weu."
  default     = ""
}

variable "suffix" {
  type        = string
  description = "Optional suffix for globally unique names, e.g. \"01\"."
  default     = ""
}
