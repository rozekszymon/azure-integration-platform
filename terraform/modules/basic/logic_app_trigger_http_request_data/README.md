# Logic App HTTP trigger callback URL

Reads the callback URL (with SAS signature) of a Logic App HTTP request trigger via the AzAPI provider, e.g. to store it in Key Vault or an APIM named value.

## Usage

```hcl
module "logic_app_trigger_http_request_data" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/logic_app_trigger_http_request_data?ref=main"

  logic_app_id = module.logic_app.id
  trigger_name = "manual"
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azapi | >= 2.0, < 3.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azapi | >= 2.0, < 3.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azapi_resource_action.logicapp_callbackurl](https://registry.terraform.io/providers/Azure/azapi/latest/docs/data-sources/resource_action) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| logic\_app\_id | ID of the logic app | `string` | n/a | yes |
| trigger\_name | Name for the trigger | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| trigger\_endpoint | Full callback URL of the trigger, including the SAS signature. |
| trigger\_name | n/a |
| trigger\_signature | Only the sig= part of the callback URL. |
<!-- END_TF_DOCS -->
