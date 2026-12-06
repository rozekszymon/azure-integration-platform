// Log Analytics workspace + workspace-based Application Insights, the monitoring base for every other stack.

module "log_analytics_workspace" {
  source = "../../basic/log_analytics_workspace"

  name                = var.log_analytics_workspace_name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.log_analytics_sku
  retention_in_days   = var.retention_in_days
  daily_quota_gb      = var.daily_quota_gb
  tags                = var.tags
}

module "application_insights" {
  source = "../../basic/application_insights"

  name                         = var.application_insights_name
  location                     = var.location
  resource_group_name          = var.resource_group_name
  log_analytics_workspace_id   = module.log_analytics_workspace.id
  application_type             = var.application_type
  retention_in_days            = var.retention_in_days
  daily_data_cap_in_gb         = var.application_insights_daily_data_cap_in_gb
  sampling_percentage          = var.sampling_percentage
  local_authentication_enabled = var.application_insights_local_authentication_enabled
  tags                         = var.tags
}
