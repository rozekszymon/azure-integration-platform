# Monitoring (composite)

Log Analytics workspace + workspace-based Application Insights. The monitoring base used by the other composites.

## Usage

```hcl
module "monitoring" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/composite/monitoring?ref=main"

  location                     = "westeurope"
  resource_group_name          = "rg-integration-dev-weu"
  log_analytics_workspace_name = "log-integration-dev-weu"
  application_insights_name    = "appi-integration-dev-weu"
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| application\_insights | ../../basic/application_insights | n/a |
| log\_analytics\_workspace | ../../basic/log_analytics_workspace | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| application\_insights\_name | Name of the Application Insights component. | `string` | n/a | yes |
| location | Azure region. | `string` | n/a | yes |
| log\_analytics\_workspace\_name | Name of the Log Analytics workspace. | `string` | n/a | yes |
| resource\_group\_name | Resource group for the monitoring resources. | `string` | n/a | yes |
| application\_insights\_daily\_data\_cap\_in\_gb | Daily data cap of Application Insights in GB. | `number` | `5` | no |
| application\_insights\_local\_authentication\_enabled | Allow telemetry ingestion with the instrumentation key (false = Entra ID only). | `bool` | `true` | no |
| application\_type | Application Insights application type. | `string` | `"web"` | no |
| daily\_quota\_gb | Daily ingestion cap of the workspace in GB (-1 = no cap). | `number` | `5` | no |
| log\_analytics\_sku | Log Analytics SKU. | `string` | `"PerGB2018"` | no |
| retention\_in\_days | Retention in days for both the workspace and Application Insights. | `number` | `30` | no |
| sampling\_percentage | Ingestion sampling percentage in Application Insights (100 = keep everything). | `number` | `100` | no |
| tags | Tags for all resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| application\_insights\_connection\_string | n/a |
| application\_insights\_id | n/a |
| application\_insights\_instrumentation\_key | n/a |
| log\_analytics\_workspace\_customer\_id | Workspace (customer) GUID, used by agents and queries. |
| log\_analytics\_workspace\_id | Resource ID of the Log Analytics workspace. Pass this to the log\_analytics\_workspace\_id inputs of other modules. |
| log\_analytics\_workspace\_name | n/a |
<!-- END_TF_DOCS -->
