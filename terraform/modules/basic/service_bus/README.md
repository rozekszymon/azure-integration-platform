# Service Bus Namespace

Creates a Service Bus namespace (Basic, Standard or Premium) with optional SAS authorization rule, managed identity and diagnostics. For a namespace with queues/topics/subscriptions in one go, use the `composite/service_bus_messaging` module.

## Usage

```hcl
module "service_bus" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/service_bus?ref=main"

  name                = "sbns-integration-dev-weu-01"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"
  sku                 = "Standard"
  local_auth_enabled  = false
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
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_servicebus_namespace.service_bus](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_namespace) | resource |
| [azurerm_servicebus_namespace_authorization_rule.authorization_rule](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_namespace_authorization_rule) | resource |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Name of the service bus. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| authorization\_rule | Manages a ServiceBus Namespace authorization Rule within the ServiceBus. | <pre>object({<br/>    listen = bool<br/>    send   = bool<br/>    manage = bool<br/>  })</pre> | `null` | no |
| capacity | Messaging units for the Premium SKU (1, 2, 4, 8 or 16). Ignored for other SKUs. | `number` | `1` | no |
| diagnostics\_enabled | Send diagnostics to log\_analytics\_workspace\_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log\_analytics\_workspace\_id is set. | `bool` | `null` | no |
| identity\_type | Managed identity type for the namespace: SystemAssigned, UserAssigned, "SystemAssigned, UserAssigned" or null for none. | `string` | `null` | no |
| local\_auth\_enabled | Allow SAS (connection string) authentication. Set to false to force Entra ID / managed identity. | `bool` | `true` | no |
| log\_analytics\_workspace\_id | Specifies the ID of a Log Analytics Workspace where diagnostics data should be sent. | `string` | `null` | no |
| minimum\_tls\_version | Minimum TLS version: 1.2 or 1.3. | `string` | `"1.2"` | no |
| network\_rule\_set | Namespace firewall: allowed IP ranges and subnets. Null leaves the namespace open to all networks. | <pre>object({<br/>    default_action           = optional(string, "Deny")<br/>    trusted_services_allowed = optional(bool, true)<br/>    ip_rules                 = optional(list(string), [])<br/>    subnet_ids               = optional(list(string), []) // subnets with the Microsoft.ServiceBus service endpoint (Premium only)<br/>  })</pre> | `null` | no |
| premium\_messaging\_partitions | Number of messaging partitions for the Premium SKU (1, 2 or 4). Ignored for other SKUs. | `number` | `1` | no |
| public\_network\_access\_enabled | Whether the namespace is reachable over the public network. | `bool` | `true` | no |
| sku | SKU of the Service Bus namespace: Basic, Standard or Premium. Topics need Standard or Premium. | `string` | `"Standard"` | no |
| tags | Tags to apply to the namespace. | `map(string)` | `{}` | no |
| user\_assigned\_identity\_ids | User-assigned identity IDs, used when identity\_type includes UserAssigned. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| authorization\_rule\_primary\_connection\_string | n/a |
| endpoint | n/a |
| id | Namespace resource ID (same as namespace\_id). |
| name | n/a |
| namespace\_id | n/a |
| primary\_access\_connection\_string | n/a |
| primary\_access\_key | n/a |
| principal\_id | Principal ID of the system-assigned identity, if enabled. |
<!-- END_TF_DOCS -->
