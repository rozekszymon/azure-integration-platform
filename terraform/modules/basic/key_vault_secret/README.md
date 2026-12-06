# Key Vault Secret (read)

Reads an existing Key Vault secret and returns its value and versionless ID.

## Usage

```hcl
module "key_vault_secret" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/key_vault_secret?ref=main"

  secret_name  = "sql-password"
  key_vault_id = module.key_vault.id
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
| [azurerm_key_vault_secret.secret](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/key_vault_secret) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| key\_vault\_id | ID of the Key Vault that holds the secret. | `string` | n/a | yes |
| secret\_name | Name of the secret to read. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| key\_vault\_secret\_value | The secret value. |
| versionless\_id | Versionless ID of the secret, useful for Key Vault references in app settings. |
<!-- END_TF_DOCS -->
