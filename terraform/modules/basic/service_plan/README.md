# App Service Plan

Creates an App Service plan (`azurerm_service_plan`) with optional CPU/memory based autoscaling and diagnostics.

## Usage

```hcl
module "service_plan" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/service_plan?ref=main"

  name                = "asp-integration-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"
  os_type             = "Linux"
  sku_name            = "P0v3"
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
| [azurerm_monitor_autoscale_setting.autoscale_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_autoscale_setting) | resource |
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_service_plan.sp](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/service_plan) | resource |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Name of the service plan. | `string` | n/a | yes |
| os\_type | The OS type for the service plan. Possible values can be found on https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/service_plan#os_type | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| sku\_name | The SKU for the plan. Possible values can be found on https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/service_plan#sku_name | `string` | n/a | yes |
| default\_scaling\_capacity | The number of instances that are available for scaling if metrics are not available for evaluation. | `number` | `1` | no |
| enable\_autoscaling | Indicates whether autoscaling should be turned on. | `bool` | `false` | no |
| loganalytics\_diagnostic\_setting | Specifies the log categories that have to be sent to Log analytics. | <pre>object({<br/>    workspace_id = string,                 // log analytics workspace ID<br/>    categories   = optional(list(string)), // null list,means send all categories<br/>    metrics      = optional(list(string)), // null list means send all metrics<br/>  })</pre> | `null` | no |
| maximum\_scaling\_capacity | The maximum number of instances for this resource. | `number` | `3` | no |
| minimum\_scaling\_capacity | The minimum number of instances for this resource. | `number` | `1` | no |
| scaling\_rules | Scaling rules for autoscaling. | <pre>set(object({<br/>    metric_name         = string<br/>    scale_out_threshold = number<br/>    scale_in_threshold  = number<br/>  }))</pre> | <pre>[<br/>  {<br/>    "metric_name": "CpuPercentage",<br/>    "scale_in_threshold": 20,<br/>    "scale_out_threshold": 80<br/>  }<br/>]</pre> | no |
| tags | Tags to apply to the service plan and autoscale setting. | `map(string)` | `{}` | no |
| worker\_count | Number of workers (instances). Null lets Azure decide. | `number` | `null` | no |
| zone\_balancing\_enabled | Spread instances across availability zones (Premium v3 / Elastic Premium and supported regions only). | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| name | n/a |
| os\_type | n/a |
<!-- END_TF_DOCS -->
