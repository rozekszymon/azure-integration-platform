# Resource Group

Creates a resource group with optional `ReadOnly` or `CanNotDelete` management locks.

## Usage

```hcl
module "resource_group" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/resource_group?ref=main"

  name         = "rg-integration-dev-weu"
  location     = "westeurope"
  cannotdelete = true
  tags         = { environment = "dev" }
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
| [azurerm_management_lock.resource-group-cannotdelete](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/management_lock) | resource |
| [azurerm_management_lock.resource-group-readonly](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/management_lock) | resource |
| [azurerm_resource_group.resource_group](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Name of the resource group. | `string` | n/a | yes |
| cannotdelete | Protect all elements in this resource group from deletion. Example use: in production environments to avoid deletes on purpose or by mistake. Creating the lock needs Microsoft.Authorization/locks/* (Owner or User Access Administrator), and the lock blocks deleting role assignments in the group. | `bool` | `false` | no |
| readonly | Make all elements in this resource group read only. Example use: in production environments to avoid changes on purpose or by mistake. Creating the lock needs Microsoft.Authorization/locks/* (Owner or User Access Administrator). | `bool` | `false` | no |
| tags | Optional tags for the resource group. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| location | n/a |
| name | n/a |
<!-- END_TF_DOCS -->
