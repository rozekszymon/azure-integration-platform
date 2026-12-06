# Logic App (Consumption)

Creates a Logic App (Consumption) workflow and optionally deploys its definition from an exported ARM template or a Bicep file (built with `az bicep build` during apply).

## Usage

```hcl
module "logic_app" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/logic_app?ref=main"

  logic_app_name       = "logic-orders-dev-weu"
  location             = "westeurope"
  resource_group_name  = "rg-integration-dev-weu"
  use_managed_identity = true

  templates_files = {
    arm_template_path = "${path.module}/workflows/orders.json"
  }
  arm_parameters = {
    workflowName = "logic-orders-dev-weu"
  }
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |
| local | >= 2.5, < 3.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |
| local | >= 2.5, < 3.0 |
| terraform | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_logic_app_workflow.workflow](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/logic_app_workflow) | resource |
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_resource_group_template_deployment.workflow_deployment](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group_template_deployment) | resource |
| [terraform_data.bicep_build](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |
| [local_file.workflow_json](https://registry.terraform.io/providers/hashicorp/local/latest/docs/data-sources/file) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| logic\_app\_name | Name of the Logic App (Consumption) workflow. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| arm\_parameters | Parameter values for the ARM template. | `any` | `{}` | no |
| diagnostics\_enabled | Send diagnostics to log\_analytics\_workspace\_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log\_analytics\_workspace\_id is set. | `bool` | `null` | no |
| enabled | If this workflow should be enabled by default or not, defaults to true | `bool` | `true` | no |
| log\_analytics\_workspace\_id | Specifies the ID of a Log Analytics Workspace where diagnostics data should be sent. | `string` | `null` | no |
| log\_retention\_days | Deprecated and unused: retention is configured on the Log Analytics workspace. Kept so existing callers do not break. | `number` | `30` | no |
| module\_dir | Module direcory | `string` | `"."` | no |
| tags | Tags to apply to the workflow. | `map(string)` | `{}` | no |
| templates\_files | Optional workflow definition: either a Bicep file (built with az bicep build) or an exported ARM template. Leave both null to create an empty workflow. | <pre>object({<br/>    bicep_path        = optional(string),<br/>    arm_template_path = optional(string)<br/>  })</pre> | <pre>{<br/>  "arm_template_path": null,<br/>  "bicep_path": null<br/>}</pre> | no |
| trigger\_ip\_address\_range | IP address range allowed to call HTTP trigger | `set(string)` | <pre>[<br/>  "0.0.0.0/0"<br/>]</pre> | no |
| trigger\_oauth\_policy\_claims | Claims validated by OAuth policy in HTTP trigger | `map(string)` | `{}` | no |
| use\_managed\_identity | Enable a system-assigned managed identity. | `bool` | `false` | no |
| user\_assigned\_identity\_ids | List of user-assigned managed identity IDs | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| endpoint | n/a |
| enpoint | Deprecated: misspelled, use "endpoint". |
| id | n/a |
| name | n/a |
| principal\_id | Principal ID of the system-assigned identity, or null. |
<!-- END_TF_DOCS -->
