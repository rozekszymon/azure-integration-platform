# Log Analytics Workspace

Creates a Log Analytics workspace, optionally sending its own audit logs to itself.

## Usage

```hcl
module "log_analytics_workspace" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/log_analytics_workspace?ref=main"

  name                = "log-integration-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"
  retention_in_days   = 30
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
| [azurerm_log_analytics_workspace.workspace](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/log_analytics_workspace) | resource |
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Specifies the name of the Log Analytics Workspace. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| daily\_quota\_gb | The workspace daily quota for ingestion in GB. Use -1 for no cap. | `number` | `5` | no |
| loganalytics\_diagnostic\_setting | Specifies the log categories that have to be sent to Log analytics. | <pre>object({<br/>    categories       = optional(list(string)), // null list,means send all categories<br/>    metrics          = optional(list(string)), // null list means send all metrics<br/>    destination_type = optional(string),       // AzureDiagnostics or Dedicated<br/>  })</pre> | `null` | no |
| retention\_in\_days | The workspace data retention in days. | `number` | `30` | no |
| sku | Specifies the Sku of the Log Analytics Workspace. | `string` | `"PerGB2018"` | no |
| tags | Tags to apply to the workspace. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| location | n/a |
| name | n/a |
| primary\_key | n/a |
| workspace\_id | n/a |
<!-- END_TF_DOCS -->
