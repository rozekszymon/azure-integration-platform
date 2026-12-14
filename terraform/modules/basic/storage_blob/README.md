# Storage Blob

Uploads a local file as a blob and returns its URL. There is no SAS token: whoever reads the blob gets a data role
on its container (see [connections](../connections)), and the storage account keeps Shared Key access off.

## Usage

```hcl
module "storage_blob" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/storage_blob?ref=main"

  remote_file_name     = "openapi.json"
  storage_container_id = module.storage_container.id
  local_source         = "${path.module}/openapi.json"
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
| [azurerm_storage_blob.storage_blob](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_blob) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| remote\_file\_name | The name of the storage blob. Must be unique within the storage container. | `string` | n/a | yes |
| storage\_container\_id | ID of the storage container (output id of the storage\_container module). Replaces storage\_account\_name and storage\_container\_name, removed in azurerm 5.0. | `string` | n/a | yes |
| content\_type | Content type of the blob. | `string` | `null` | no |
| local\_source | Absolute path to a local file to upload. | `string` | `null` | no |
| type | The type of the storage blob: Append, Block or Page. | `string` | `"Block"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| url | Blob URL. Readers get Storage Blob Data Reader (or a connection with kind storage\_container) instead of a SAS token. |
<!-- END_TF_DOCS -->
