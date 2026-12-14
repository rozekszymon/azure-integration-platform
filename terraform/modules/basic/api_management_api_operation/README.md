# API Management API Operation

Adds an operation with its own policy to an existing API Management API.

## Usage

```hcl
module "api_management_api_operation" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/api_management_api_operation?ref=main"

  operation_id           = "get-order"
  operation_display_name = "Get order"
  description            = "Returns one order"
  http_method            = "GET"
  url_template           = "/orders/{id}"
  api_name               = module.orders_api.api_name
  api_management_name    = module.api_management.name
  resource_group_name    = "rg-integration-dev-weu"

  template_parameters = [{ name = "id", type = "string", required = true }]
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_api_management_api_operation.operation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_operation) | resource |
| [azurerm_api_management_api_operation_policy.operation-policies](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_operation_policy) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| api\_management\_name | The name of the APIM instance where the named value should be. | `string` | n/a | yes |
| api\_name | The name of API Management API | `string` | n/a | yes |
| description | The operation description | `string` | n/a | yes |
| http\_method | The HTTP method. Valid values: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_operation#method | `string` | n/a | yes |
| operation\_display\_name | The APIM operation display name | `string` | n/a | yes |
| operation\_id | The operation id | `string` | n/a | yes |
| required\_roles | App roles (any of) the caller's token must hold for this operation, e.g. ["Orders.Write"] for POST. Checked on the token that the API policy validated (context.Variables["jwt"]); a missing role returns 403. An empty list accepts any role of the API: set it on purpose. | `list(string)` | n/a | yes |
| resource\_group\_name | The name of the resource group where the APIM is located. | `string` | n/a | yes |
| url\_template | The URL template | `string` | n/a | yes |
| custom\_backend\_policy | Additional backend xml policies | `string` | `null` | no |
| custom\_outbound\_policy | Additional outbound xml policies | `string` | `null` | no |
| custom\_xml\_policy\_append | Additional xml policies to add to the policy | `string` | `null` | no |
| custom\_xml\_policy\_prepend | Additional xml policies to add to the policy before the default authentification policies are applied | `string` | `null` | no |
| template\_parameters | n/a | <pre>list(object({<br/>    name     = string<br/>    type     = string<br/>    required = bool<br/>  }))</pre> | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| operation\_id | n/a |
<!-- END_TF_DOCS -->
