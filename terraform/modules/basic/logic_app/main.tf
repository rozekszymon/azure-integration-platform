locals {
  // Remove need for specifying the "value" field for every parameter
  parameters_content = {
    for key, value in var.arm_parameters :
    key => { "value" = value }
  }

  do_bicep_build    = var.templates_files.bicep_path != null
  deploy_definition = var.templates_files.arm_template_path != null || local.do_bicep_build
}

resource "azurerm_logic_app_workflow" "workflow" {
  name                = var.logic_app_name
  location            = var.location
  resource_group_name = var.resource_group_name
  enabled             = var.enabled
  tags                = var.tags

  dynamic "identity" {
    for_each = length(var.user_assigned_identity_ids) > 0 ? [1] : var.use_managed_identity ? [1] : []
    content {
      type = length(var.user_assigned_identity_ids) > 0 ? "UserAssigned" : "SystemAssigned"

      identity_ids = length(var.user_assigned_identity_ids) > 0 ? var.user_assigned_identity_ids : null
    }
  }

  dynamic "access_control" {
    for_each = length(var.trigger_oauth_policy_claims) > 0 ? [1] : []
    content {
      trigger {
        allowed_caller_ip_address_range = var.trigger_ip_address_range
        open_authentication_policy {
          name = "Default"
          dynamic "claim" {
            for_each = var.trigger_oauth_policy_claims
            content {
              name  = claim.key
              value = claim.value
            }
          }
        }
      }
    }
  }
}

// Deploy workflow as ARM template conditional when arm_template_path is specified
// To export the ARM template from the Azure portal go to Logic App > Automation > Export Template
resource "azurerm_resource_group_template_deployment" "workflow_deployment" {
  count               = local.deploy_definition ? 1 : 0
  name                = "${var.logic_app_name}-deployment"
  resource_group_name = var.resource_group_name
  deployment_mode     = "Incremental"
  template_content    = var.templates_files.arm_template_path != null ? file(var.templates_files.arm_template_path) : data.local_file.workflow_json[0].content
  parameters_content  = jsonencode(local.parameters_content)

  depends_on = [azurerm_logic_app_workflow.workflow]
}

data "azurerm_monitor_diagnostic_categories" "diagnostic_categories" {
  count       = local.diagnostics_enabled ? 1 : 0
  resource_id = azurerm_logic_app_workflow.workflow.id
}

// Write logs and metrics to log analytics if specified
resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  count                      = local.diagnostics_enabled ? 1 : 0
  name                       = "diag-${var.logic_app_name}"
  target_resource_id         = azurerm_logic_app_workflow.workflow.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = data.azurerm_monitor_diagnostic_categories.diagnostic_categories[0].log_category_types

    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = data.azurerm_monitor_diagnostic_categories.diagnostic_categories[0].metrics

    content {
      category = enabled_metric.value
    }
  }
}

// Builds the Bicep file to workflow.json on every apply (terraform_data replaces the old null_resource).
// Requires the Azure CLI with Bicep on the machine that runs Terraform.
resource "terraform_data" "bicep_build" {
  count            = local.do_bicep_build ? 1 : 0
  triggers_replace = [timestamp()]

  provisioner "local-exec" {
    command     = "az bicep build --file ${var.templates_files.bicep_path} --outfile workflow.json"
    working_dir = var.module_dir
  }
}

data "local_file" "workflow_json" {
  count      = local.do_bicep_build ? 1 : 0
  depends_on = [terraform_data.bicep_build]
  filename   = "${var.module_dir}/workflow.json"
}

moved {
  from = null_resource.bicep_build
  to   = terraform_data.bicep_build
}

locals {
  // An explicit flag keeps count known at plan time when the workspace is created in the same apply.
  diagnostics_enabled = var.diagnostics_enabled != null ? var.diagnostics_enabled : var.log_analytics_workspace_id != null
}
