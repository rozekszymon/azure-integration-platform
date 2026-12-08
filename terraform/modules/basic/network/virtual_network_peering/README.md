# Virtual network peering

Creates one direction of a VNet peering. A working peering needs both directions: call the module in the spoke (spoke to hub, `use_remote_gateways` if the hub has a VPN or ExpressRoute gateway) and in the hub (hub to spoke, `allow_gateway_transit`). When the hub lives in another subscription, call it with a provider for that subscription.

Microsoft docs: [Virtual network peering](https://learn.microsoft.com/azure/virtual-network/virtual-network-peering-overview), [Hub-spoke network topology in Azure](https://learn.microsoft.com/azure/architecture/networking/architecture/hub-spoke).

## Usage

```hcl
module "spoke_to_hub" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/network/virtual_network_peering?ref=main"

  name                      = "peer-spoke-to-hub"
  resource_group_name       = "rg-network-dev-weu"
  virtual_network_name      = "vnet-integration-dev-weu"
  remote_virtual_network_id = var.hub_virtual_network_id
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
| [azurerm_virtual_network_peering.peering](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network_peering) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name of the peering, e.g. peer-<local>-to-<remote>. | `string` | n/a | yes |
| remote\_virtual\_network\_id | ID of the remote virtual network. It may live in another subscription of the same or another tenant. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the local virtual network. | `string` | n/a | yes |
| virtual\_network\_name | Name of the local virtual network. | `string` | n/a | yes |
| allow\_forwarded\_traffic | Accept traffic that a network virtual appliance (e.g. a hub firewall) forwards from outside the remote network. | `bool` | `true` | no |
| allow\_gateway\_transit | Hub side: let the remote network use this network's VPN/ExpressRoute gateway. | `bool` | `false` | no |
| allow\_virtual\_network\_access | Let resources in the two networks reach each other. | `bool` | `true` | no |
| use\_remote\_gateways | Spoke side: use the remote (hub) gateway. The hub side must set allow\_gateway\_transit. | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | ID of the peering. |
| name | Name of the peering. |
<!-- END_TF_DOCS -->
