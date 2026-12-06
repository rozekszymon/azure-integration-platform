output "names" {
  description = "Names of the created named values. Reference them in policies as {{name}}."
  value       = keys(azurerm_api_management_named_value.named_value)
}
