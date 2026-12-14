output "resource_group_name" {
  value = var.create_resource_group ? module.resource_group[0].name : var.resource_group_name
}

output "resource_group_id" {
  description = "ID of the resource group, or null when it was created outside this module (create_resource_group = false)."
  value       = var.create_resource_group ? module.resource_group[0].id : null
}

output "service_plan_id" {
  description = "Pass this to function_app_stack as existing_service_plan_id."
  value       = module.service_plan.id
}

output "sku_name" {
  value = local.sku_name
}

output "zone_balancing_enabled" {
  description = "Whether the plan spreads its instances over availability zones."
  value       = local.zone_balanced
}

output "delete_lock_enabled" {
  description = "Whether Terraform puts a CanNotDelete lock on the resource group (false by default: the owner locks it, see lock_production)."
  value       = var.create_resource_group && local.is_production_like && var.lock_production
}
