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
| time | >= 0.12, < 1.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| key\_vault | ../../basic/key_vault | n/a |
| monitoring | ../monitoring | n/a |
| private\_endpoint | ../../basic/network/private_endpoint | n/a |
| resource\_group | ../../basic/resource_group | n/a |
| service\_bus | ../service_bus_messaging | n/a |
| workload\_identity | ../../basic/user_assigned_identity | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| environment | Environment short name, e.g. dev, tst, acc, prd. | `string` | n/a | yes |
| location | Azure region, e.g. westeurope. | `string` | n/a | yes |
| workload | Short workload name used in resource names, e.g. "integration". | `string` | n/a | yes |
| create\_resource\_group | Create the resource group. Set to false to deploy into resource\_group\_name. | `bool` | `true` | no |
| create\_workload\_identity | Create a shared user-assigned identity for workloads that cannot use their own. It gets no data roles here: declare what it talks to with the connections module (the workload\_identity output's principal\_id), so it never holds Sender and Receiver on the whole namespace. Prefer one system-assigned identity per application. | `bool` | `false` | no |
| deployer\_writes\_secrets | Give the identity running Terraform Key Vault Secrets Officer on the shared vault. Only when this Terraform writes secrets there; off by default. | `bool` | `false` | no |
| key\_vault\_administrators | Object IDs of groups (never single users) that get "Key Vault Secrets Officer". | `list(string)` | `[]` | no |
| key\_vault\_network\_acls | Key Vault firewall. Null denies everything except trusted Azure services; add subnets or IPs to let them in. | <pre>object({<br/>    bypass                     = optional(string, "AzureServices")<br/>    default_action             = optional(string, "Deny")<br/>    ip_rules                   = optional(list(string), [])<br/>    virtual_network_subnet_ids = optional(list(string), [])<br/>  })</pre> | `null` | no |
| key\_vault\_public\_network\_access\_enabled | Allow public network access to the Key Vault. | `bool` | `true` | no |
| key\_vault\_purge\_protection\_enabled | Enable purge protection on the Key Vault. On by default; turn it off only for test environments that are destroyed and recreated. Cannot be turned off again. | `bool` | `true` | no |
| key\_vault\_soft\_delete\_retention\_days | Soft delete retention of the Key Vault (7-90), set once at creation. | `number` | `90` | no |
| location\_short | Optional short region code in names, e.g. weu. | `string` | `""` | no |
| log\_daily\_quota\_gb | Daily ingestion cap of the workspace in GB (-1 = no cap). | `number` | `5` | no |
| log\_retention\_in\_days | Retention of Log Analytics and Application Insights. | `number` | `30` | no |
| name\_overrides | Override generated names. Keys: resource\_group, log\_analytics, application\_insights, key\_vault, service\_bus, identity. | `map(string)` | `{}` | no |
| name\_suffix | Optional suffix for globally unique names (Key Vault, Service Bus), e.g. "01" or a short random string. | `string` | `""` | no |
| private\_endpoint | Create private endpoints for the shared Key Vault and the Service Bus namespace in subnet\_id, with DNS records in the key\_vault and service\_bus zones. Null creates none. | <pre>object({<br/>    subnet_id            = string<br/>    private_dns_zone_ids = optional(map(string), {}) // service key => zone ID, e.g. the private_dns_zone_ids output of integration_network<br/>    key_vault            = optional(bool, true)<br/>    service_bus          = optional(bool, true) // needs the Premium SKU<br/>  })</pre> | `null` | no |
| resource\_group\_delete\_lock | Put a CanNotDelete lock on the created resource group. Needs Microsoft.Authorization/locks/* (Owner or User Access Administrator): the pipeline identity of this repository (Contributor + conditioned RBAC Administrator) does not have it, so leave this false and let the subscription owner lock the group with scripts/setup/lock-resource-groups.sh (.ps1). A CanNotDelete lock also blocks deleting role assignments and resources in the group, so Terraform replacements fail while it is set. | `bool` | `false` | no |
| resource\_group\_name | Existing resource group, used when create\_resource\_group is false. | `string` | `null` | no |
| service\_bus\_local\_auth\_enabled | Allow SAS connection strings on Service Bus. Off by default: applications connect with managed identity and the exact data role on their topic or subscription. | `bool` | `false` | no |
| service\_bus\_network\_rule\_set | Service Bus firewall. With subnet\_ids this is the service endpoint way of locking the namespace to your network. | <pre>object({<br/>    default_action           = optional(string, "Deny")<br/>    trusted_services_allowed = optional(bool, true)<br/>    ip_rules                 = optional(list(string), [])<br/>    subnet_ids               = optional(list(string), []) // subnets with the Microsoft.ServiceBus service endpoint (Premium only)<br/>  })</pre> | `null` | no |
| service\_bus\_public\_network\_access\_enabled | Allow public network access to the Service Bus namespace. Set to false when clients only use the private endpoint. | `bool` | `true` | no |
| service\_bus\_queues | Queues keyed by name, same shape as the queues input of the service\_bus\_messaging composite. | <pre>map(object({<br/>    max_delivery_count                   = optional(number, 10)<br/>    lock_duration                        = optional(string, "PT1M")<br/>    default_message_ttl                  = optional(string, "P14D")<br/>    max_size_in_megabytes                = optional(number, 1024)<br/>    requires_session                     = optional(bool, false)<br/>    requires_duplicate_detection         = optional(bool, false)<br/>    dead_lettering_on_message_expiration = optional(bool, true)<br/>    partitioning_enabled                 = optional(bool, false)<br/>    forward_to                           = optional(string)<br/>    forward_dead_lettered_messages_to    = optional(string)<br/>  }))</pre> | `{}` | no |
| service\_bus\_sku | Service Bus SKU: Standard or Premium. | `string` | `"Standard"` | no |
| service\_bus\_topics | Topics keyed by name, each with its subscriptions keyed by name, same shape as the topics input of the service\_bus\_messaging composite. | <pre>map(object({<br/>    default_message_ttl          = optional(string, "P14D")<br/>    max_size_in_megabytes        = optional(number, 1024)<br/>    requires_duplicate_detection = optional(bool, false)<br/>    partitioning_enabled         = optional(bool, false)<br/>    support_ordering             = optional(bool, true)<br/><br/>    subscriptions = optional(map(object({<br/>      max_delivery_count                   = optional(number, 10)<br/>      lock_duration                        = optional(string, "PT1M")<br/>      requires_session                     = optional(bool, false)<br/>      default_message_ttl                  = optional(string, "P14D")<br/>      dead_lettering_on_message_expiration = optional(bool, true)<br/>      sql_filter_query                     = optional(string)<br/>      correlation_filter = optional(object({<br/>        id                  = optional(string)<br/>        label               = optional(string)<br/>        content_type        = optional(string)<br/>        message_id          = optional(string)<br/>        reply_to            = optional(string)<br/>        reply_to_session_id = optional(string)<br/>        session_id          = optional(string)<br/>        to                  = optional(string)<br/>        properties          = optional(map(string))<br/>      }))<br/>      forward_to = optional(string)<br/>    })), {})<br/>  }))</pre> | `{}` | no |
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
| security | Security settings as deployed, for tests and reviews: the Service Bus namespace, the Key Vault, and the roles of the shared identity (none: declare connections instead). |
| service\_bus\_fully\_qualified\_namespace | <name>.servicebus.windows.net, for identity-based clients and Function triggers. |
| service\_bus\_namespace\_id | n/a |
| service\_bus\_queue\_ids | n/a |
| service\_bus\_subscription\_ids | n/a |
| service\_bus\_topic\_ids | n/a |
| tags | Tags used by the landing zone, handy for workloads deployed on top of it. |
| workload\_identity | Shared user-assigned identity (id, client\_id, principal\_id), or null. |
<!-- END_TF_DOCS -->
