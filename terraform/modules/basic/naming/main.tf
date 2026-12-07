// Pure naming module (no resources): one place that decides the names for the three layers
// of an integration platform, so every stack derives the same names from the same inputs.
//
//   shared      : platform resources used by all workloads (Service Bus, API Management, monitoring)
//   workload    : resources shared by the applications of one workload (resource group, App Service plan)
//   application : one deployable app (resource group, Function App, storage, Key Vault, App Insights, identity)

locals {
  env    = var.environment
  region = var.location_short == "" ? "" : "-${var.location_short}"
  sfx    = var.suffix == "" ? "" : "-${var.suffix}"

  shared_base   = "${var.shared_name}-${local.env}${local.region}"
  workload_base = "${var.workload}-${local.env}${local.region}"
  app_base      = var.application == null ? null : "${var.workload}-${var.application}-${local.env}${local.region}"

  // Names without dashes for resources that do not allow them; Key Vault and storage are capped at 24 characters.
  app_compact = var.application == null ? null : replace("${var.workload}${var.application}${local.env}${var.location_short}${var.suffix}", "-", "")

  shared = {
    resource_group          = "rg-${local.shared_base}"
    log_analytics_workspace = "log-${local.shared_base}"
    service_bus_namespace   = "sbns-${local.shared_base}${local.sfx}"
    api_management          = "apim-${local.shared_base}${local.sfx}"
    virtual_network         = "vnet-${local.shared_base}"
  }

  workload = {
    resource_group   = "rg-${local.workload_base}"
    app_service_plan = "asp-${local.workload_base}"
  }

  application = var.application == null ? null : {
    resource_group         = "rg-${local.app_base}"
    function_app           = "func-${local.app_base}${local.sfx}"
    application_insights   = "appi-${local.app_base}"
    user_assigned_identity = "id-${local.app_base}"
    key_vault              = substr("kv${local.app_compact}", 0, 24)
    storage_account        = substr("st${local.app_compact}", 0, 24)
  }
}
