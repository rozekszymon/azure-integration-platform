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
  description = "Specifies the name of the application insights component."
}

variable "application_type" {
  type        = string
  description = "Specifies the type of application insights to create."
  default     = "web"
}

variable "daily_data_cap_in_gb" {
  type        = number
  description = "Specifies the application insights daily data volume cap in GB."
  default     = 5
}

variable "retention_in_days" {
  type        = number
  description = "Specifies the retention period in days."
  default     = 30
}

variable "sampling_percentage" {
  type        = number
  description = "Specifies the percentage of the data produced by the monitored application that is sampled for application insights telemetry."
  default     = 20.0
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "ID of the Log Analytics workspace. Required: classic (non workspace-based) Application Insights was retired by Microsoft."
}

variable "local_authentication_enabled" {
  type        = bool
  description = "Allow ingestion with the instrumentation key. Set to false to require Entra ID authenticated telemetry."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to Application Insights."
  default     = {}
}