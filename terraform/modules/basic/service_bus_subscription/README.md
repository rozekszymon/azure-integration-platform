# Service Bus Subscription

Creates a topic subscription with an optional SQL or correlation filter. Without a filter a catch-all `1=1` rule is created so the subscription always receives messages.

## Usage

```hcl
module "service_bus_subscription" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/service_bus_subscription?ref=main"

  name             = "erp"
  topic_id         = module.service_bus_topic.id
  sql_filter_query = "source = 'webshop'"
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
| [azurerm_servicebus_subscription.service_bus_subscription](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_subscription) | resource |
| [azurerm_servicebus_subscription_rule.correlation_filter](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_subscription_rule) | resource |
| [azurerm_servicebus_subscription_rule.default_route_all_sql_filter](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_subscription_rule) | resource |
| [azurerm_servicebus_subscription_rule.sql_filter](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_subscription_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name of the subscription. | `string` | n/a | yes |
| topic\_id | ID of the topic to subscribe to. | `string` | n/a | yes |
| auto\_delete\_on\_idle | The idle interval after which the topic is automatically deleted. | `string` | `"P10675199DT2H48M5.4775807S"` | no |
| correlation\_filter | Represents a correlation filter to be evaluated against a BrokeredMessage. | <pre>object({<br/>    id                  = optional(string), //correlation_Id<br/>    label               = optional(string),<br/>    content_type        = optional(string),<br/>    message_id          = optional(string),<br/>    reply_to            = optional(string),<br/>    reply_to_session_id = optional(string),<br/>    session_id          = optional(string),<br/>    to                  = optional(string),<br/>    properties          = optional(any),<br/>  })</pre> | `null` | no |
| dead\_lettering\_on\_filter\_evaluation\_error | Boolean flag which controls whether the Subscription has dead letter support on filter evaluation exceptions. | `bool` | `false` | no |
| dead\_lettering\_on\_message\_expiration | Boolean flag which controls whether the Subscription has dead letter support when a message expires. | `bool` | `false` | no |
| default\_message\_ttl | The Default message timespan to live. | `string` | `"P14D"` | no |
| enable\_batched\_operations | Boolean flag which controls whether the Subscription supports batched operations. | `bool` | `true` | no |
| forward\_to | The name of a Queue or Topic to automatically forward messages to. | `string` | `null` | no |
| lock\_duration | The lock duration for the subscription. | `string` | `"PT1M"` | no |
| max\_delivery\_count | Maximum number of deliveries. | `number` | `1` | no |
| requires\_session | Boolean flag which controls whether this Subscription supports the concept of a session. | `bool` | `false` | no |
| sql\_filter\_query | Represents a filter written in SQL language-based syntax that to be evaluated against a BrokeredMessage. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| name | n/a |
<!-- END_TF_DOCS -->
