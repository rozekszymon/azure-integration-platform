// Workload layer: one resource group and one App Service plan shared by all applications
// (Function Apps, APIs) of a workload. The plan size follows the environment:
// production-like environments get the production SKU, the rest the cheaper one.

locals {
  is_production_like = contains(var.production_environments, var.environment)
  sku_name           = local.is_production_like ? var.production_sku : var.non_production_sku
  zone_balanced      = local.is_production_like && var.production_zone_balancing
}

module "resource_group" {
  source = "../../basic/resource_group"
  count  = var.create_resource_group ? 1 : 0

  name         = var.resource_group_name
  location     = var.location
  cannotdelete = local.is_production_like && var.lock_production
  tags         = var.tags
}

moved {
  from = module.resource_group
  to   = module.resource_group[0]
}

module "service_plan" {
  source = "../../basic/service_plan"

  name                     = var.service_plan_name
  location                 = var.location
  resource_group_name      = var.create_resource_group ? module.resource_group[0].name : var.resource_group_name
  os_type                  = var.os_type
  sku_name                 = local.sku_name
  zone_balancing_enabled   = local.zone_balanced
  worker_count             = local.zone_balanced ? var.production_zone_worker_count : null
  enable_autoscaling       = local.is_production_like && var.production_autoscaling
  minimum_scaling_capacity = var.autoscale_minimum
  default_scaling_capacity = var.autoscale_minimum
  maximum_scaling_capacity = var.autoscale_maximum
  tags                     = var.tags
}
