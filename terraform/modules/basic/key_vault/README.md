# Key Vault

Creates a Key Vault with either RBAC (recommended) or access policies, optional firewall and diagnostics. `secret_administrators` / `secret_readers` become role assignments (Key Vault Secrets Officer / User) when RBAC is enabled, or access policies otherwise.

> `secret_administrators` and `secret_readers` are used as `for_each` keys in RBAC mode, so pass object IDs that are known at plan time (existing users, groups or identities). For identities created in the same apply, create the role assignment next to the identity instead (see the `integration_landing_zone` composite).

## Usage

```hcl
module "key_vault" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/key_vault?ref=main"

  name                = "kvintegrationdevweu01"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"
  enable_rbac         = true

  secret_administrators      = ["<group-object-id>"]
  log_analytics_workspace_id = module.log_analytics_workspace.id
  diagnostics_enabled        = true
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |
| time | >= 0.12, < 1.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |
| time | >= 0.12, < 1.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| role\_catalogue | ../role_catalogue | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_key_vault.key_vault](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault) | resource |
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_role_assignment.current_principal](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.secret_administrators](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.secret_readers](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [time_sleep.current_principal_propagation](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/sleep) | resource |
| [azurerm_client_config.current](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config) | data source |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Name of the key vault. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| add\_current\_principal\_as\_administrator | Add the identity running Terraform as a secret administrator. | `bool` | `true` | no |
| current\_principal\_type | Principal type of the identity running Terraform, for its Secrets Officer assignment (RBAC). The pipelines sign in as a ServicePrincipal. | `string` | `"ServicePrincipal"` | no |
| diagnostics\_enabled | Send diagnostics to log\_analytics\_workspace\_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log\_analytics\_workspace\_id is set. | `bool` | `null` | no |
| enable\_rbac | Use the Azure RBAC permission model (recommended by Microsoft). false falls back to access policies, which the role catalogue and the pipeline identity's condition cannot limit. | `bool` | `true` | no |
| enabled\_for\_template\_deployment | Specifies whether Azure Resource Manager is permitted to retrieve secrets from the key vault. | `bool` | `true` | no |
| log\_analytics\_workspace\_id | ID of a log analytics workspace (optional). | `string` | `null` | no |
| network\_acls | Optional network ACLs for the Key Vault. Leave null to keep the firewall open. | <pre>object({<br/>    bypass                     = optional(string, "AzureServices")<br/>    default_action             = optional(string, "Deny")<br/>    ip_rules                   = optional(list(string), [])<br/>    virtual_network_subnet_ids = optional(list(string), [])<br/>  })</pre> | `null` | no |
| public\_network\_access\_enabled | Whether public network access is allowed for this Key Vault. | `bool` | `true` | no |
| purge\_protection\_enabled | Enables purge protection for key vault. Cannot be undone! | `bool` | `false` | no |
| role\_propagation\_wait | How long to wait after the deployer's Key Vault Secrets Officer assignment is created, so a secret written right after it does not fail with 403 (Azure RBAC can take up to 10 minutes). A duration such as "60s" or "2m". | `string` | `"60s"` | no |
| secret\_administrators | Object IDs that get full secret permissions. Uses access policies, or the "Key Vault Secrets Officer" role when RBAC is enabled. Do not include the deployer here when add\_current\_principal\_as\_administrator is true. | `list(string)` | `[]` | no |
| secret\_principal\_type | Principal type of every ID in secret\_readers and secret\_administrators (RBAC). Give roles to groups, not to users: the role catalogue and the pipeline identity's condition only allow Group and ServicePrincipal. | `string` | `"Group"` | no |
| secret\_readers | Object IDs that get read access to secrets (Get, List). Uses access policies, or the "Key Vault Secrets User" role when RBAC is enabled. | `list(string)` | `[]` | no |
| sku | Name of the sku used for the key vault. | `string` | `"standard"` | no |
| soft\_delete\_retention\_days | The number of days items should be retained after soft delete. | `number` | `7` | no |
| tags | Tags to apply to the Key Vault. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| name | n/a |
| tenant\_id | n/a |
| uri | n/a |
<!-- END_TF_DOCS -->
