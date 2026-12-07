# Private DNS zone

Creates a private DNS zone, for example `privatelink.servicebus.windows.net`, and links it to the virtual networks that must resolve private endpoint addresses through it. Link names are the map keys, so keep them static.

Use the zone names from [Azure Private Endpoint private DNS zone values](https://learn.microsoft.com/azure/private-link/private-endpoint-dns). See also [What is a private Azure DNS zone?](https://learn.microsoft.com/azure/dns/private-dns-privatednszone) and [Azure Private Endpoint DNS integration](https://learn.microsoft.com/azure/private-link/private-endpoint-dns-integration).

## Usage

```hcl
module "service_bus_zone" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/network/private_dns_zone?ref=main"

  name                = "privatelink.servicebus.windows.net"
  resource_group_name = "rg-network-dev-weu"

  virtual_network_links = {
    spoke = { virtual_network_id = module.virtual_network.id }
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

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_private_dns_zone.zone](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_zone) | resource |
| [azurerm_private_dns_zone_virtual_network_link.link](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_zone_virtual_network_link) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Zone name, e.g. privatelink.vaultcore.azure.net. Use the zone names from the Microsoft list of private endpoint DNS zones. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the zone. Private DNS zones are global resources. | `string` | n/a | yes |
| tags | Tags for the zone and its links. | `map(string)` | `{}` | no |
| virtual\_network\_links | Virtual network links keyed by link name. Keys must be known at plan time (use static names such as "spoke" or "hub"). | <pre>map(object({<br/>    virtual_network_id   = string<br/>    registration_enabled = optional(bool, false)       // auto-register VM records; leave false for privatelink zones<br/>    resolution_policy    = optional(string, "Default") // NxDomainRedirectAsInternet falls back to public DNS for names without a record<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | ID of the private DNS zone. |
| name | Name of the private DNS zone. |
| virtual\_network\_link\_ids | Link name => link ID. |
<!-- END_TF_DOCS -->
