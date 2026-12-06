# Service Bus Topic

Creates a Service Bus topic.

## Usage

```hcl
module "service_bus_topic" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/service_bus_topic?ref=main"

  name         = "orders"
  namespace_id = module.service_bus.namespace_id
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
| [azurerm_servicebus_topic.service_bus_topic](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_topic) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name of the topic. | `string` | n/a | yes |
| namespace\_id | Namespace of the Service Bus. | `string` | n/a | yes |
| auto\_delete\_on\_idle | timespan duration of the idle interval after which the Topic is automatically deleted. | `string` | `"P10675199DT2H48M5.4775807S"` | no |
| default\_message\_ttl | Default TTL (time to live) of messages with unspecified TTL. | `string` | `"P14D"` | no |
| duplicate\_detection\_history\_time\_window | ISO 8601 timespan duration during which duplicates can be detected. | `string` | `"PT10M"` | no |
| enable\_batched\_operations | Enables Server-Side batched operations. | `bool` | `true` | no |
| enable\_express | Whether Express Entities are enabled. | `bool` | `false` | no |
| enable\_partitioning | Enable the topic to be partitioned across multiple message brokers. | `bool` | `false` | no |
| max\_size\_in\_megabytes | Maximum topic size in MB. | `number` | `1024` | no |
| requires\_duplicate\_detection | Enable duplication detection. | `bool` | `false` | no |
| status | The Status of the Service Bus Topic. | `string` | `"Active"` | no |
| support\_ordering | Whether or not the topic supports ordering | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| name | n/a |
<!-- END_TF_DOCS -->
