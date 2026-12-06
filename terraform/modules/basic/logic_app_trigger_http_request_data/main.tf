// Reads the callback URL (including the SAS signature) of an HTTP request trigger.
data "azapi_resource_action" "logicapp_callbackurl" {
  type                   = "Microsoft.Logic/workflows/triggers@2019-05-01"
  resource_id            = "${var.logic_app_id}/triggers/${var.trigger_name}"
  action                 = "listCallbackUrl"
  method                 = "POST"
  response_export_values = ["value"]
}
