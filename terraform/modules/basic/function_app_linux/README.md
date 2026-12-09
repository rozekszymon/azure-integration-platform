# Linux Function App

Creates a Linux Function App with runtime stack, Application Insights, managed identity (system and/or user assigned), IP restrictions, VNet integration and diagnostics. Secure defaults: HTTPS only, TLS 1.2, FTPS disabled, basic publishing credentials off, 64-bit worker. For the full setup (storage, plan, role assignments) use `composite/function_app_stack`.

## Usage

```hcl
module "function_app_linux" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/function_app_linux?ref=main"

  name                       = "func-orders-dev-weu"
  location                   = "westeurope"
  resource_group_name        = "rg-integration-dev-weu"
  service_plan_id            = module.service_plan.id
  storage_account_name       = module.storage_account.name
  storage_account_access_key = module.storage_account.primary_access_key
  use_managed_identity       = true

  application_stack = {
    dotnet_version              = "10.0"
    use_dotnet_isolated_runtime = true
  }
  application_insights_connection_string = module.application_insights.connection_string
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
| [azurerm_app_service_virtual_network_swift_connection.vnet_integration](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/app_service_virtual_network_swift_connection) | resource |
| [azurerm_linux_function_app.function_app](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_function_app) | resource |
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Specifies the name of the function app. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| service\_plan\_id | The ID of the Service Plan within which to create this Function App. | `string` | n/a | yes |
| storage\_account\_name | The backend storage account name which will be used by this Function App (such as the dashboard, logs). | `string` | n/a | yes |
| always\_on | Should the Function App be loaded at all times? | `bool` | `false` | no |
| app\_scale\_limit | The number of workers this function app can scale out to. Only applicable to apps on the Consumption and Premium plan. | `number` | `200` | no |
| app\_settings | App settings of the Function App. | `map(string)` | `{}` | no |
| application\_insights\_connection\_string | Application Insights connection string. | `string` | `null` | no |
| application\_stack | Runtime stack. Set exactly one language version, e.g. { dotnet\_version = "10.0", use\_dotnet\_isolated\_runtime = true }. | <pre>object({<br/>    dotnet_version              = optional(string)<br/>    use_dotnet_isolated_runtime = optional(bool)<br/>    python_version              = optional(string)<br/>    node_version                = optional(string)<br/>    java_version                = optional(string)<br/>    powershell_core_version     = optional(string)<br/>  })</pre> | `null` | no |
| basic\_publishing\_credentials\_enabled | Enable FTP and WebDeploy basic auth publishing credentials. Off by default; deploy with Entra ID instead. | `bool` | `false` | no |
| connection\_strings | Connection strings for the function app. | <pre>list(object({<br/>    name  = string<br/>    type  = string<br/>    value = string<br/>  }))</pre> | `[]` | no |
| diagnostics\_enabled | Send diagnostics to log\_analytics\_workspace\_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log\_analytics\_workspace\_id is set. | `bool` | `null` | no |
| dotnet\_isolated | Specifies if it is isolated function app. | `bool` | `false` | no |
| dotnet\_version | Shortcut for a .NET stack (e.g. "10.0"). Ignored when application\_stack is set. | `string` | `""` | no |
| https\_only | Only allow HTTPS traffic. | `bool` | `true` | no |
| integration\_subnet\_id | Define the subnet in which the Function App runs. | `string` | `null` | no |
| ip\_restriction\_default\_action | Action for traffic that matches no ip\_restriction rule: Allow or Deny. Traffic through a private endpoint is not subject to access restrictions, so Deny without rules closes only the public endpoint. | `string` | `"Allow"` | no |
| ip\_restrictions | A List of objects representing ip restrictions. | <pre>list(object({<br/>    ip_address                = optional(string),<br/>    service_tag               = optional(string),<br/>    virtual_network_subnet_id = optional(string),<br/>    name                      = optional(string),<br/>    priority                  = optional(number),<br/>    action                    = optional(string),<br/><br/>    headers = optional(list(object({<br/>      x_azure_fdid      = optional(list(string)),<br/>      x_fd_health_probe = optional(list(string)),<br/>      x_forwarded_for   = optional(list(string)),<br/>      x_forwarded_host  = optional(list(string))<br/>    })))<br/>  }))</pre> | `[]` | no |
| key\_vault\_reference\_identity\_id | ID of the user-assigned identity used to resolve Key Vault references. Null uses the system-assigned identity. | `string` | `null` | no |
| log\_analytics\_workspace\_id | ID of a log analytics workspace (optional). | `string` | `null` | no |
| minimum\_tls\_version | Minimum TLS version for inbound requests. | `string` | `"1.2"` | no |
| public\_network\_access\_enabled | Allow public network access to the Function App. | `bool` | `true` | no |
| route\_all\_outbound\_traffic | Defines whether all outbound traffic of the Function App is routed. | `bool` | `false` | no |
| runtime\_version | The runtime version associated with the Function App. | `string` | `"~4"` | no |
| scm\_ip\_restriction\_default\_action | Action for SCM traffic that matches no scm\_ip\_restrictions rule: Allow or Deny. Null uses ip\_restriction\_default\_action. | `string` | `null` | no |
| scm\_ip\_restrictions | Access restrictions of the SCM (Kudu) site. Only used when scm\_use\_main\_ip\_restriction is false. | <pre>list(object({<br/>    ip_address                = optional(string),<br/>    service_tag               = optional(string),<br/>    virtual_network_subnet_id = optional(string),<br/>    name                      = optional(string),<br/>    priority                  = optional(number),<br/>    action                    = optional(string),<br/><br/>    headers = optional(list(object({<br/>      x_azure_fdid      = optional(list(string)),<br/>      x_fd_health_probe = optional(list(string)),<br/>      x_forwarded_for   = optional(list(string)),<br/>      x_forwarded_host  = optional(list(string))<br/>    })))<br/>  }))</pre> | `[]` | no |
| scm\_use\_main\_ip\_restriction | Apply the ip\_restrictions and ip\_restriction\_default\_action of the app to the SCM (Kudu) site too. Set to false to give the SCM site its own rules (scm\_ip\_restrictions), e.g. to allow only the deployment agent. | `bool` | `true` | no |
| storage\_account\_access\_key | The access key of the backend storage account. Not used when storage\_uses\_managed\_identity is true. | `string` | `null` | no |
| storage\_uses\_managed\_identity | Access the backend storage account with the managed identity instead of an access key (AzureWebJobsStorage\_\_accountName). Give the identity Storage Blob Data Owner, plus Storage Queue and Table Data Contributor for queue triggers and diagnostic events. | `bool` | `false` | no |
| tags | Tags to apply to the Function App. | `map(string)` | `{}` | no |
| use\_32\_bit\_worker | Use a 32-bit worker process. Defaults to 64-bit, which is what current .NET and Python workers expect. | `bool` | `false` | no |
| use\_managed\_identity | Enable a system-assigned managed identity. | `bool` | `false` | no |
| user\_assigned\_identity\_ids | List of user-assigned managed identity IDs | `list(string)` | `[]` | no |
| vnet\_integration\_enabled | Create the VNet integration for integration\_subnet\_id. Set to true when the subnet is created in the same apply. Null means: enabled when integration\_subnet\_id is set. | `bool` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| default\_hostname | n/a |
| id | n/a |
| inbound\_access | How the app and its SCM (Kudu) site accept public traffic: public\_network\_access\_enabled, default\_action, scm\_uses\_main\_rules and scm\_default\_action. |
| name | n/a |
| outbound\_ip\_address\_list | n/a |
| principal\_id | Principal ID of the system-assigned identity, or null. |
<!-- END_TF_DOCS -->
