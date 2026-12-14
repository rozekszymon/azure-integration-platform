# API Management Subscription

Creates a product-scoped subscription. The optional Key Vault copy uses a write-only argument. Increment version after key rotation or replacement. The APIM subscription resource may retain the source key in state.

## Usage

```hcl
module "api_management_subscription" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/api_management_subscription?ref=main"

  name                = "orders"
  display_name        = "ORDERS"
  api_management_name = "apim-shared-dev-weu"
  resource_group_name = "rg-shared-dev-weu"
  product_name        = "orders"

  key_vault_secret = {
    version      = 1
    key_vault_id = module.orders_app.key_vault_id
    name         = "ErpApi--Headers--Ocp-Apim-Subscription-Key"
  }
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.11 |
| azurerm | >= 5.0, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_api_management_subscription.subscription](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_subscription) | resource |
| [azurerm_key_vault_secret.primary_key](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault_secret) | resource |
| [azurerm_api_management_product.product](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/api_management_product) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| api\_management\_name | Name of the API Management service. | `string` | n/a | yes |
| name | Subscription id (name) in API Management. | `string` | n/a | yes |
| product\_name | Product id to scope the subscription to. Required: an all-APIs key is not allowed. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the API Management service. | `string` | n/a | yes |
| allow\_tracing | Allow request tracing with this subscription key. Keep false outside development. | `bool` | `false` | no |
| display\_name | Display name. Defaults to name. | `string` | `null` | no |
| key\_vault\_secret | Store the primary key as this Key Vault secret. Null skips it. | <pre>object({<br/>    key_vault_id = string<br/>    version      = number<br/>    name         = string // e.g. "ErpApi--Headers--Ocp-Apim-Subscription-Key" for .NET configuration<br/>  })</pre> | `null` | no |
| state | active, suspended, submitted, rejected, cancelled or expired. | `string` | `"active"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| key\_vault\_secret\_versionless\_id | n/a |
<!-- END_TF_DOCS -->
