# Key Vault Secrets (put once)

Creates secrets once and then ignores value changes, so secrets can be rotated outside Terraform without drift. Secret values never appear as `for_each` keys in the plan.

## Usage

```hcl
module "key_vault_secrets_put_once" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/key_vault_secrets_put_once?ref=main"

  key_vault_id = module.key_vault.id
  secrets = [
    { secret_name = "external-api-key", secret_value = var.external_api_key },
    { secret_name = "placeholder", secret_value = "change-me", content_type = "text/plain" },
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
| [azurerm_key_vault_secret.secret](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault_secret) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| key\_vault\_id | ID of the key vault. | `string` | n/a | yes |
| secrets | A list containing secret objects. | <pre>list(object({<br/>    secret_name     = string<br/>    secret_value    = string<br/>    expiration_date = optional(string)<br/>    content_type    = optional(string)<br/>  }))</pre> | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| secrets | Map of secret name to its value and versionless ID. |
| versionless\_ids | Map of secret name to versionless secret ID (not sensitive), e.g. for @Microsoft.KeyVault(SecretUri=...) references. |
<!-- END_TF_DOCS -->
