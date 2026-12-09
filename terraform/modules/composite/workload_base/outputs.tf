output "resource_group_name" {
  value = module.resource_group.name
}

output "resource_group_id" {
  value = module.resource_group.id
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
