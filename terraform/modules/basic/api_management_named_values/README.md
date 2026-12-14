# API Management Named Values

Creates API Management named values, using plain values for public settings and versionless Key Vault references for secrets.

## Usage

```hcl
module "api_management_named_values" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/api_management_named_values?ref=main"

  api_management_name = module.api_management.name
  resource_group_name = "rg-integration-dev-weu"
  named_values = [
    { name = "backend-scope", value = "api://orders-backend/.default" },
    { name = "erp-api-key", key_vault_secret_id = module.secrets.versionless_ids["erp-api-key"] },
  ]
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
| [azurerm_api_management_named_value.named_value](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_named_value) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| api\_management\_name | The name of the APIM instance where the named value should be. | `string` | n/a | yes |
| named\_values | List of named values to add to the api management instance. | <pre>list(object({<br/>    name                = string,<br/>    value               = optional(string),<br/>    encrypt             = optional(bool, false), // Legacy flag. Secret values require a Key Vault reference.<br/>    key_vault_secret_id = optional(string),      // Versionless Key Vault secret ID; APIM's identity needs the Key Vault Secrets User role<br/>    identity_client_id  = optional(string),      // Client ID of a user-assigned identity for Key Vault access; null uses the system-assigned identity<br/>    tags                = optional(list(string))<br/>  }))</pre> | n/a | yes |
| resource\_group\_name | The name of the resource group where the APIM is located. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| names | Names of the created named values. Reference them in policies as {{name}}. |
<!-- END_TF_DOCS -->
