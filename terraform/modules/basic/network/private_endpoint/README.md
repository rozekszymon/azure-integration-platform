# Private endpoint

Creates a private endpoint for one sub-resource of a PaaS service (`blob`, `vault`, `namespace`, `sites`, ...) with a DNS zone group, so Azure writes the A record into the private DNS zone and removes it when the endpoint goes. The network interface gets a readable name (`<name>-nic`).

Microsoft docs: [What is a private endpoint?](https://learn.microsoft.com/azure/private-link/private-endpoint-overview) (with the list of sub-resources per service), [Private DNS zone values](https://learn.microsoft.com/azure/private-link/private-endpoint-dns).

## Usage

```hcl
module "service_bus_endpoint" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/network/private_endpoint?ref=main"

  name                 = "pe-sbns-shared-dev-weu-namespace"
  location             = "westeurope"
  resource_group_name  = "rg-shared-dev-weu"
  subnet_id            = module.network.subnet_ids["private-endpoints"]
  target_resource_id   = module.service_bus.namespace_id
  subresource_name     = "namespace"
  private_dns_zone_ids = [module.network.private_dns_zone_ids["service_bus"]]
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
| [azurerm_private_endpoint.private_endpoint](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_endpoint) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | Azure region. Must be the region of the virtual network, not necessarily of the target resource. | `string` | n/a | yes |
| name | Name of the private endpoint, e.g. pe-<resource>-<subresource>. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the private endpoint. | `string` | n/a | yes |
| subnet\_id | Subnet the endpoint gets its private IP from. Use a dedicated private endpoint subnet. | `string` | n/a | yes |
| subresource\_name | Target sub-resource (group ID): blob, queue, table, file, vault, namespace, sites, Sql, Table, configurationStores, Gateway, ... | `string` | n/a | yes |
| target\_resource\_id | ID of the resource to connect to (storage account, Key Vault, Service Bus namespace, Function App, ...). | `string` | n/a | yes |
| network\_interface\_name | Name of the network interface Azure creates. Null uses <name>-nic. | `string` | `null` | no |
| private\_dns\_zone\_ids | Private DNS zones that get the A record, e.g. the privatelink.blob.core.windows.net zone for blob. Empty skips the DNS zone group (manage DNS yourself). | `list(string)` | `[]` | no |
| tags | Tags for the private endpoint. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | ID of the private endpoint. |
| name | Name of the private endpoint. |
| network\_interface\_id | ID of the network interface of the endpoint. |
| private\_ip\_address | Private IP address of the endpoint. |
<!-- END_TF_DOCS -->
