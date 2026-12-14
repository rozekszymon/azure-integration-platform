# Key Vault Secret (reference)

Returns the reference to an existing Key Vault secret (versionless ID and a ready-made
`@Microsoft.KeyVault(SecretUri=...)` app setting value) without reading the value, so the secret never reaches the
plan file or the state. The application reads it at runtime with its own identity and Key Vault Secrets User.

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
| [azurerm_key_vault.vault](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/key_vault) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| key\_vault\_id | ID of the Key Vault that holds the secret. | `string` | n/a | yes |
| secret\_name | Name of the secret to read. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| app\_setting\_reference | Ready-made app setting value: @Microsoft.KeyVault(SecretUri=<versionless id>). |
| versionless\_id | Versionless ID of the secret, for @Microsoft.KeyVault(SecretUri=...) references in app settings or APIM named values. |
<!-- END_TF_DOCS -->
