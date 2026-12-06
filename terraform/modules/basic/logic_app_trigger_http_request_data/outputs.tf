// azapi 2.x returns output as an object, so no jsondecode() is needed any more.
output "trigger_endpoint" {
  description = "Full callback URL of the trigger, including the SAS signature."
  value       = data.azapi_resource_action.logicapp_callbackurl.output.value
  sensitive   = true
}

output "trigger_name" {
  value = var.trigger_name
}

output "trigger_signature" {
  description = "Only the sig= part of the callback URL."
  value       = element(split("&sig=", data.azapi_resource_action.logicapp_callbackurl.output.value), 1)
  sensitive   = true
}
