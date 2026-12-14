# Key Vault Secrets (put once)

Writes secrets once with write-only values (`value_wo`, Terraform >= 1.11): the values reach Key Vault but never the
plan file or the state. They are written again only when `value_version` goes up, so a secret rotated in Key Vault
causes no drift. Only names and metadata are `for_each` keys.

Use it only for secrets that cannot be replaced by a managed identity, such as a key of an external API.

## Usage

```hcl
variable "external_api_key" {
  type      = string
  sensitive = true
  ephemeral = true
}

module "key_vault_secrets_put_once" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/key_vault_secrets_put_once?ref=main"

  key_vault_id  = module.key_vault.id
  secrets       = [{ secret_name = "ExternalApi--Key", content_type = "text/plain" }]
  secret_values = { "ExternalApi--Key" = var.external_api_key }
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
| [azurerm_key_vault_secret.secret](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault_secret) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| key\_vault\_id | ID of the key vault. | `string` | n/a | yes |
| secret\_values | Secret values by secret\_name. Ephemeral and write-only: never stored in the plan file or the state, so pass them again at apply time. | `map(string)` | n/a | yes |
| secrets | The secrets to create: names and metadata only. The values come from secret\_values. | <pre>list(object({<br/>    secret_name     = string<br/>    expiration_date = optional(string)<br/>    content_type    = optional(string)<br/>  }))</pre> | n/a | yes |
| value\_version | Raise by one to write the values again (rotation through Terraform). Leave it to keep values set or rotated in Key Vault. | `number` | `1` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| versionless\_ids | Map of secret name to versionless secret ID, e.g. for @Microsoft.KeyVault(SecretUri=...) references. There is no output with the values. |
<!-- END_TF_DOCS -->
