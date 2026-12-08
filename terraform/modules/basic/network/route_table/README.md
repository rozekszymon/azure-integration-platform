# Route table

Creates a route table with user-defined routes keyed by route name, for example `0.0.0.0/0` to the private IP of a firewall in the hub (forced tunnelling). Associate it with subnets through the [subnet](../subnet) module.

Microsoft docs: [Virtual network traffic routing](https://learn.microsoft.com/azure/virtual-network/virtual-networks-udr-overview), [Route network traffic with a route table](https://learn.microsoft.com/azure/virtual-network/tutorial-create-route-table).

## Usage

```hcl
module "route_table" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/network/route_table?ref=main"

  name                          = "rt-integration-dev-weu"
  location                      = "westeurope"
  resource_group_name           = "rg-network-dev-weu"
  bgp_route_propagation_enabled = false

  routes = {
    default-to-firewall = {
      address_prefix         = "0.0.0.0/0"
      next_hop_type          = "VirtualAppliance"
      next_hop_in_ip_address = var.firewall_private_ip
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

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_route.route](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/route) | resource |
| [azurerm_route_table.route_table](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/route_table) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | Azure region. | `string` | n/a | yes |
| name | Name of the route table. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the route table. | `string` | n/a | yes |
| bgp\_route\_propagation\_enabled | Accept routes learned from a VPN/ExpressRoute gateway. Set to false when all traffic must go through the firewall. | `bool` | `true` | no |
| routes | Routes keyed by route name. | <pre>map(object({<br/>    address_prefix         = string           // CIDR or service tag, e.g. 0.0.0.0/0<br/>    next_hop_type          = string           // VirtualAppliance, VirtualNetworkGateway, VnetLocal, Internet or None<br/>    next_hop_in_ip_address = optional(string) // private IP of the firewall / appliance, for VirtualAppliance<br/>  }))</pre> | `{}` | no |
| tags | Tags for the route table. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | ID of the route table. |
| name | Name of the route table. |
<!-- END_TF_DOCS -->
