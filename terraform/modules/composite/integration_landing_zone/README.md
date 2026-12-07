# Integration landing zone (composite)

The shared base of an Azure integration platform in one module: resource group (optional delete lock), Log Analytics + Application Insights, an RBAC Key Vault, a Service Bus namespace with queues/topics/subscriptions, and a shared user-assigned workload identity with Key Vault Secrets User, Service Bus Data Sender/Receiver and Monitoring Metrics Publisher. All diagnostics go to the workspace. This is the **shared** layer: it owns the topics, while each application (`function_app_stack`) owns its own subscriptions. Names follow `<type>-<workload>-<env>-<region>` and can be overridden.

```mermaid
flowchart LR
  RG[Resource group] --> LAW[Log Analytics]
  LAW --> APPI[Application Insights]
  RG --> KV[Key Vault RBAC]
  RG --> SB[Service Bus namespace]
  SB --> T[Topics and subscriptions]
  SB --> Q[Queues]
  RG --> ID[Workload identity]
  ID -. Secrets User .-> KV
  ID -. Data Sender/Receiver .-> SB
  KV -. diagnostics .-> LAW
  SB -. diagnostics .-> LAW
```

## Usage

```hcl
module "integration_landing_zone" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/composite/integration_landing_zone?ref=main"

  workload       = "integration"
  environment    = "dev"
  location       = "westeurope"
  location_short = "weu"
  name_suffix    = "01"

  key_vault_administrators = ["<entra-group-object-id>"]

  service_bus_topics = {
    orders = {
      subscriptions = {
        erp   = { sql_filter_query = "source = 'webshop'" }
        audit = {}
      }
    }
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

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| key\_vault | ../../basic/key_vault | n/a |
| monitoring | ../monitoring | n/a |
| private\_endpoint | ../../basic/network/private_endpoint | n/a |
| resource\_group | ../../basic/resource_group | n/a |
| service\_bus | ../service_bus_messaging | n/a |
| workload\_identity | ../../basic/user_assigned_identity | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_role_assignment.workload_identity](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| environment | Environment short name, e.g. dev, tst, acc, prd. | `string` | n/a | yes |
| location | Azure region, e.g. westeurope. | `string` | n/a | yes |
| workload | Short workload name used in resource names, e.g. "integration". | `string` | n/a | yes |
| create\_resource\_group | Create the resource group. Set to false to deploy into resource\_group\_name. | `bool` | `true` | no |
| create\_workload\_identity | Create a shared user-assigned identity with Key Vault Secrets User, Service Bus Data Sender/Receiver and Monitoring Metrics Publisher. | `bool` | `true` | no |
| key\_vault\_administrators | Object IDs (users or groups) that get "Key Vault Secrets Officer". The identity running Terraform is always added. | `list(string)` | `[]` | no |
| key\_vault\_network\_acls | Optional Key Vault firewall. | <pre>object({<br/>    bypass                     = optional(string, "AzureServices")<br/>    default_action             = optional(string, "Deny")<br/>    ip_rules                   = optional(list(string), [])<br/>    virtual_network_subnet_ids = optional(list(string), [])<br/>  })</pre> | `null` | no |
| key\_vault\_public\_network\_access\_enabled | Allow public network access to the Key Vault. | `bool` | `true` | no |
| key\_vault\_purge\_protection\_enabled | Enable purge protection on the Key Vault. Cannot be turned off again. | `bool` | `false` | no |
| key\_vault\_soft\_delete\_retention\_days | Soft delete retention of the Key Vault (7-90). | `number` | `7` | no |
| location\_short | Optional short region code in names, e.g. weu. | `string` | `""` | no |
| log\_daily\_quota\_gb | Daily ingestion cap of the workspace in GB (-1 = no cap). | `number` | `5` | no |
| log\_retention\_in\_days | Retention of Log Analytics and Application Insights. | `number` | `30` | no |
| name\_overrides | Override generated names. Keys: resource\_group, log\_analytics, application\_insights, key\_vault, service\_bus, identity. | `map(string)` | `{}` | no |
| name\_suffix | Optional suffix for globally unique names (Key Vault, Service Bus), e.g. "01" or a short random string. | `string` | `""` | no |
| private\_endpoint | Create private endpoints for the shared Key Vault and the Service Bus namespace in subnet\_id, with DNS records in the key\_vault and service\_bus zones. Null creates none. | <pre>object({<br/>    subnet_id            = string<br/>    private_dns_zone_ids = optional(map(string), {}) // service key => zone ID, e.g. the private_dns_zone_ids output of integration_network<br/>    key_vault            = optional(bool, true)<br/>    service_bus          = optional(bool, true) // needs the Premium SKU<br/>  })</pre> | `null` | no |
| resource\_group\_delete\_lock | Put a CanNotDelete lock on the created resource group (recommended for production). | `bool` | `false` | no |
| resource\_group\_name | Existing resource group, used when create\_resource\_group is false. | `string` | `null` | no |
| service\_bus\_local\_auth\_enabled | Allow SAS connection strings on Service Bus. Set to false to force managed identity. | `bool` | `true` | no |
| service\_bus\_network\_rule\_set | Service Bus firewall. With subnet\_ids this is the service endpoint way of locking the namespace to your network. | <pre>object({<br/>    default_action           = optional(string, "Deny")<br/>    trusted_services_allowed = optional(bool, true)<br/>    ip_rules                 = optional(list(string), [])<br/>    subnet_ids               = optional(list(string), []) // subnets with the Microsoft.ServiceBus service endpoint (Premium only)<br/>  })</pre> | `null` | no |
| service\_bus\_public\_network\_access\_enabled | Allow public network access to the Service Bus namespace. Set to false when clients only use the private endpoint. | `bool` | `true` | no |
| service\_bus\_queues | Queues, same shape as the queues input of the service\_bus\_messaging composite. | `any` | `{}` | no |
| service\_bus\_sku | Service Bus SKU: Standard or Premium. | `string` | `"Standard"` | no |
| service\_bus\_topics | Topics with subscriptions, same shape as the topics input of the service\_bus\_messaging composite. | `any` | `{}` | no |
| tags | Extra tags. workload, environment and managed\_by are always added. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| application\_insights\_connection\_string | n/a |
| application\_insights\_id | n/a |
| key\_vault\_id | n/a |
| key\_vault\_uri | n/a |
| location | n/a |
| log\_analytics\_workspace\_id | n/a |
| names | Resource names that were used. |
| private\_endpoint\_ip\_addresses | Sub-resource (vault, namespace) => private IP address of its private endpoint. |
| resource\_group\_name | n/a |
| service\_bus\_fully\_qualified\_namespace | <name>.servicebus.windows.net, for identity-based clients and Function triggers. |
| service\_bus\_namespace\_id | n/a |
| service\_bus\_queue\_ids | n/a |
| service\_bus\_subscription\_ids | n/a |
| service\_bus\_topic\_ids | n/a |
| tags | Tags used by the landing zone, handy for workloads deployed on top of it. |
| workload\_identity | Shared user-assigned identity (id, client\_id, principal\_id), or null. |
<!-- END_TF_DOCS -->
