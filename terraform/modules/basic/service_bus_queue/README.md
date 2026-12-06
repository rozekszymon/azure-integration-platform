# Service Bus Queue

Creates a Service Bus queue.

## Usage

```hcl
module "service_bus_queue" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/service_bus_queue?ref=main"

  name               = "invoices"
  namespace_id       = module.service_bus.namespace_id
  max_delivery_count = 5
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
| [azurerm_servicebus_queue.service_bus_queue](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/servicebus_queue) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name of the queue. | `string` | n/a | yes |
| namespace\_id | ID of the Service Bus namespace. | `string` | n/a | yes |
| batched\_operations\_enabled | Enable server-side batched operations. | `bool` | `true` | no |
| dead\_lettering\_on\_message\_expiration | Move expired messages to the dead-letter queue. | `bool` | `true` | no |
| default\_message\_ttl | Default message time to live (ISO 8601). | `string` | `"P14D"` | no |
| duplicate\_detection\_history\_time\_window | Duplicate detection window (ISO 8601). | `string` | `"PT10M"` | no |
| forward\_dead\_lettered\_messages\_to | Name of a queue or topic to forward dead-lettered messages to. | `string` | `null` | no |
| forward\_to | Name of a queue or topic to auto-forward messages to. | `string` | `null` | no |
| lock\_duration | Peek-lock duration (ISO 8601), max PT5M. | `string` | `"PT1M"` | no |
| max\_delivery\_count | Number of delivery attempts before a message is dead-lettered. | `number` | `10` | no |
| max\_size\_in\_megabytes | Maximum queue size in MB. | `number` | `1024` | no |
| partitioning\_enabled | Partition the queue across message brokers. | `bool` | `false` | no |
| requires\_duplicate\_detection | Enable duplicate detection. | `bool` | `false` | no |
| requires\_session | Enable sessions (FIFO per session ID). | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| name | n/a |
<!-- END_TF_DOCS -->
