# User Assigned Identity

Creates a user-assigned managed identity.

## Usage

```hcl
module "user_assigned_identity" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/user_assigned_identity?ref=main"

  name                = "id-integration-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"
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
| [azurerm_user_assigned_identity.identity](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/user_assigned_identity) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Name of the identity. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| tags | Tags to apply to the identity. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| client\_id | n/a |
| id | n/a |
| name | n/a |
| principal\_id | n/a |
<!-- END_TF_DOCS -->
