variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group for the monitoring resources."
}

variable "log_analytics_workspace_name" {
  type        = string
  description = "Name of the Log Analytics workspace."
}

variable "application_insights_name" {
  type        = string
  description = "Name of the Application Insights component."
}

variable "log_analytics_sku" {
  type        = string
  description = "Log Analytics SKU."
  default     = "PerGB2018"
}

variable "retention_in_days" {
  type        = number
  description = "Retention in days for both the workspace and Application Insights."
  default     = 30
}

variable "daily_quota_gb" {
  type        = number
  description = "Daily ingestion cap of the workspace in GB (-1 = no cap)."
  default     = 5
}

variable "application_type" {
  type        = string
  description = "Application Insights application type."
  default     = "web"
}

variable "application_insights_daily_data_cap_in_gb" {
  type        = number
  description = "Daily data cap of Application Insights in GB."
  default     = 5
}

variable "sampling_percentage" {
  type        = number
  description = "Ingestion sampling percentage in Application Insights (100 = keep everything)."
  default     = 100
}

variable "application_insights_local_authentication_enabled" {
  type        = bool
  description = "Allow telemetry ingestion with the instrumentation key (false = Entra ID only)."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags for all resources."
  default     = {}
}
