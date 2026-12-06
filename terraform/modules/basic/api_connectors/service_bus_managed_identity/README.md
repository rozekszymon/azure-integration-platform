# Logic App API connection: Service Bus (managed identity)

Deploys a `Microsoft.Web/connections` Service Bus API connection that authenticates with the Logic App's managed identity.

## Usage

```hcl
module "service_bus_managed_identity" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/api_connectors/service_bus_managed_identity?ref=main"

  connection_name                = "servicebus"
  resource_group_name            = "rg-integration-dev-weu"
  location                       = "westeurope"
  service_bus_namespace_endpoint = "sb://sbns-integration-dev-weu-01.servicebus.windows.net"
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
| [azurerm_resource_group_template_deployment.service_bus_managed_identity](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group_template_deployment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| connection\_name | Name for the connection | `string` | n/a | yes |
| location | The location of the connector, set by Azure if not provided and used to avoid deployment differences. | `string` | n/a | yes |
| resource\_group\_name | Resource group the connection should be placed in | `string` | n/a | yes |
| service\_bus\_namespace\_endpoint | The namespace endpoint for the connected service bus | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| name | n/a |
<!-- END_TF_DOCS -->
