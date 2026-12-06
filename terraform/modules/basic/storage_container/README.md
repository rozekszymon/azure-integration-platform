# Storage Container

Creates a blob container. Uses `storage_account_id` (azurerm 5.x).

## Usage

```hcl
module "storage_container" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/storage_container?ref=main"

  storage_container_name = "invoices"
  storage_account_id     = module.storage_account.id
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
| [azurerm_storage_container.storage_container](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| storage\_account\_id | Resource ID of the storage account. Replaces storage\_account\_name, which was removed in azurerm 5.0. | `string` | n/a | yes |
| storage\_container\_name | Name of the storage container. | `string` | n/a | yes |
| metadata | Metadata for the container. Keys must be lowercase. | `map(string)` | `{}` | no |
| storage\_container\_access\_type | Access level of the container: private, blob or container. | `string` | `"private"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| storage\_container\_name | n/a |
| url | Data plane URL of the container. |
<!-- END_TF_DOCS -->
