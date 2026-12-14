output "api_name" {
  value = azurerm_api_management_api.api.name
}

output "product_id" {
  value = azurerm_api_management_product.product.product_id
}

output "api_management_api_diagnostic" {
  value = (var.api_diagnostic_settings != null && var.api_management_logger_id != null) ? azurerm_api_management_api_diagnostic.api_diagnostic[0].id : null
}

output "application_id" {
  description = "Client ID of the API's app registration (also accepted as token audience)."
  value       = azuread_application.application.client_id
}

output "service_principal_object_id" {
  description = "Object ID of the API's service principal (resource_object_id for extra app role assignments)."
  value       = azuread_service_principal.application.object_id
}

output "app_role_ids" {
  description = "App role IDs by value, e.g. { \"Orders.Read\" = \"<uuid>\" }."
  value       = azuread_application.application.app_role_ids
}

output "api_audience" {
  description = "Application ID URI; callers request a token for \"<api_audience>/.default\"."
  value       = local.audience
}

output "caller_role_assignments" {
  description = "Role assignments created for var.callers, by \"<caller>/<role>\"."
  value       = { for k, v in local.caller_roles : k => v.role }
}

output "security" {
  description = "Security posture, asserted by the tests."
  value = {
    app_role_assignment_required = azuread_service_principal.application.app_role_assignment_required
    token_validation             = "validate-azure-ad-token"
    required_roles_any_of        = local.role_values
    client_application_ids       = var.allowed_client_application_ids
    subscription_required        = var.api_settings.subscription_required
    backend_type                 = var.backend_type
  }
}
