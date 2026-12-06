# Application Insights

Creates a workspace-based Application Insights component (classic Application Insights is retired, so a workspace is required).

## Usage

```hcl
module "application_insights" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/application_insights?ref=main"

  name                       = "appi-integration-dev-weu"
  location                   = "westeurope"
  resource_group_name        = "rg-integration-dev-weu"
  log_analytics_workspace_id = module.log_analytics_workspace.id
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
| [azurerm_application_insights.application_insights](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| log\_analytics\_workspace\_id | ID of the Log Analytics workspace. Required: classic (non workspace-based) Application Insights was retired by Microsoft. | `string` | n/a | yes |
| name | Specifies the name of the application insights component. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| application\_type | Specifies the type of application insights to create. | `string` | `"web"` | no |
| daily\_data\_cap\_in\_gb | Specifies the application insights daily data volume cap in GB. | `number` | `5` | no |
| local\_authentication\_enabled | Allow ingestion with the instrumentation key. Set to false to require Entra ID authenticated telemetry. | `bool` | `true` | no |
| retention\_in\_days | Specifies the retention period in days. | `number` | `30` | no |
| sampling\_percentage | Specifies the percentage of the data produced by the monitored application that is sampled for application insights telemetry. | `number` | `20` | no |
| tags | Tags to apply to Application Insights. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| app\_id | n/a |
| connection\_string | n/a |
| id | n/a |
| instrumentation\_key | n/a |
<!-- END_TF_DOCS -->
