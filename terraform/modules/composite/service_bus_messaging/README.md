# Service Bus messaging (composite)

A Service Bus namespace with its complete topology (queues, topics, subscriptions and filters) described as one map, with diagnostics.

## Usage

```hcl
module "service_bus_messaging" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/composite/service_bus_messaging?ref=main"

  name                = "sbns-integration-dev-weu-01"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"

  queues = {
    invoices = { max_delivery_count = 5 }
  }

  topics = {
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

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| namespace | ../../basic/service_bus | n/a |
| queue | ../../basic/service_bus_queue | n/a |
| subscription | ../../basic/service_bus_subscription | n/a |
| topic | ../../basic/service_bus_topic | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | Azure region. | `string` | n/a | yes |
| name | Name of the Service Bus namespace (globally unique). | `string` | n/a | yes |
| resource\_group\_name | Resource group of the namespace. | `string` | n/a | yes |
| capacity | Messaging units for Premium. | `number` | `1` | no |
| diagnostics\_enabled | Set to true when log\_analytics\_workspace\_id comes from a resource created in the same apply. Null means: enabled when the ID is set. | `bool` | `null` | no |
| local\_auth\_enabled | Allow SAS / connection string auth. Off by default: clients use managed identity and the exact data role on the entity. | `bool` | `false` | no |
| log\_analytics\_workspace\_id | Send namespace diagnostics to this Log Analytics workspace. Null disables diagnostics. | `string` | `null` | no |
| minimum\_tls\_version | Minimum TLS version. | `string` | `"1.2"` | no |
| network\_rule\_set | Namespace firewall (IP ranges and service endpoint subnets, the latter Premium only). Null leaves it open. | <pre>object({<br/>    default_action           = optional(string, "Deny")<br/>    trusted_services_allowed = optional(bool, true)<br/>    ip_rules                 = optional(list(string), [])<br/>    subnet_ids               = optional(list(string), [])<br/>  })</pre> | `null` | no |
| premium\_messaging\_partitions | Messaging partitions for Premium. | `number` | `1` | no |
| public\_network\_access\_enabled | Allow public network access. | `bool` | `true` | no |
| queues | Queues keyed by name. | <pre>map(object({<br/>    max_delivery_count                   = optional(number, 10)<br/>    lock_duration                        = optional(string, "PT1M")<br/>    default_message_ttl                  = optional(string, "P14D")<br/>    max_size_in_megabytes                = optional(number, 1024)<br/>    requires_session                     = optional(bool, false)<br/>    requires_duplicate_detection         = optional(bool, false)<br/>    dead_lettering_on_message_expiration = optional(bool, true)<br/>    partitioning_enabled                 = optional(bool, false)<br/>    forward_to                           = optional(string)<br/>    forward_dead_lettered_messages_to    = optional(string)<br/>  }))</pre> | `{}` | no |
| sku | Basic, Standard or Premium. Topics need Standard or Premium. | `string` | `"Standard"` | no |
| tags | Tags for the namespace. | `map(string)` | `{}` | no |
| topics | Topics keyed by name, each with its subscriptions keyed by name. A subscription without a filter gets a catch-all 1=1 rule. | <pre>map(object({<br/>    default_message_ttl          = optional(string, "P14D")<br/>    max_size_in_megabytes        = optional(number, 1024)<br/>    requires_duplicate_detection = optional(bool, false)<br/>    partitioning_enabled         = optional(bool, false)<br/>    support_ordering             = optional(bool, true)<br/><br/>    subscriptions = optional(map(object({<br/>      max_delivery_count                   = optional(number, 10)<br/>      lock_duration                        = optional(string, "PT1M")<br/>      requires_session                     = optional(bool, false)<br/>      default_message_ttl                  = optional(string, "P14D")<br/>      dead_lettering_on_message_expiration = optional(bool, true)<br/>      sql_filter_query                     = optional(string)<br/>      correlation_filter = optional(object({<br/>        id                  = optional(string)<br/>        label               = optional(string)<br/>        content_type        = optional(string)<br/>        message_id          = optional(string)<br/>        reply_to            = optional(string)<br/>        reply_to_session_id = optional(string)<br/>        session_id          = optional(string)<br/>        to                  = optional(string)<br/>        properties          = optional(map(string))<br/>      }))<br/>      forward_to = optional(string)<br/>    })), {})<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| endpoint | Namespace endpoint (https://<name>.servicebus.windows.net:443/). Use the host part as fully qualified namespace for managed identity clients. |
| namespace\_id | n/a |
| namespace\_name | n/a |
| queue\_ids | n/a |
| security | Security settings of the namespace as deployed (local\_auth\_enabled, public\_network\_access\_enabled, minimum\_tls\_version). |
| subscription\_ids | Map of "topic/subscription" to subscription ID. |
| topic\_ids | n/a |
<!-- END_TF_DOCS -->
