# Subnet

Creates one subnet with optional service endpoints, a delegation (for example `Microsoft.Web/serverFarms` for Function App and Web App VNet integration), and an NSG and route table association. The NSG and route table are objects (`{ id = ... }`), so they can be created in the same apply. For the common delegations the module fills in the actions Azure adds, so plans stay clean.

`private_endpoint_network_policies` defaults to `Enabled` so the subnet NSG and route table also apply to private endpoints in the subnet.

Microsoft docs: [Add, change, or delete a subnet](https://learn.microsoft.com/azure/virtual-network/virtual-network-manage-subnet), [Virtual network service endpoints](https://learn.microsoft.com/azure/virtual-network/virtual-network-service-endpoints-overview), [Subnet delegation](https://learn.microsoft.com/azure/virtual-network/subnet-delegation-overview), [Manage network policies for private endpoints](https://learn.microsoft.com/azure/private-link/disable-private-endpoint-network-policy).

## Usage

```hcl
module "app_subnet" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/network/subnet?ref=main"

  name                 = "snet-app"
  resource_group_name  = module.virtual_network.resource_group_name
  virtual_network_name = module.virtual_network.name
  address_prefixes     = ["10.20.1.0/26"]
  service_endpoints    = ["Microsoft.ServiceBus", "Microsoft.Storage", "Microsoft.KeyVault"]
  delegation           = { service_name = "Microsoft.Web/serverFarms" }

  network_security_group = { id = module.nsg.id }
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
| [azurerm_subnet.subnet](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet) | resource |
| [azurerm_subnet_network_security_group_association.network_security_group](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_network_security_group_association) | resource |
| [azurerm_subnet_route_table_association.route_table](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/subnet_route_table_association) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| address\_prefixes | Address ranges of the subnet in CIDR notation. Azure reserves 5 addresses in every subnet. | `list(string)` | n/a | yes |
| name | Name of the subnet. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the virtual network. | `string` | n/a | yes |
| virtual\_network\_name | Name of the virtual network. | `string` | n/a | yes |
| default\_outbound\_access\_enabled | Default outbound internet access for VMs in the subnet. Set to false for a private subnet (outbound then needs a NAT gateway, firewall or load balancer). Null keeps the Azure default. | `bool` | `null` | no |
| delegation | Delegate the subnet to one service, e.g. { service\_name = "Microsoft.Web/serverFarms" } for regional VNet integration of Function Apps and Web Apps. | <pre>object({<br/>    service_name = string                 // e.g. Microsoft.Web/serverFarms for App Service / Functions VNet integration<br/>    actions      = optional(list(string)) // null uses the actions Azure adds for well-known services<br/>  })</pre> | `null` | no |
| network\_security\_group | NSG to associate. An object, so the NSG can be created in the same apply. | <pre>object({<br/>    id = string<br/>  })</pre> | `null` | no |
| private\_endpoint\_network\_policies | Network policies for private endpoints in this subnet: Disabled, Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled. Enabled lets the subnet NSG and route table apply to private endpoint traffic. | `string` | `"Enabled"` | no |
| route\_table | Route table to associate, e.g. one that sends 0.0.0.0/0 to a hub firewall. | <pre>object({<br/>    id = string<br/>  })</pre> | `null` | no |
| service\_endpoints | Service endpoints to turn on, e.g. ["Microsoft.ServiceBus", "Microsoft.Storage", "Microsoft.KeyVault"]. Traffic to those services then leaves the subnet with its private source address, so their firewalls can allow this subnet. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| address\_prefixes | Address ranges of the subnet. |
| id | ID of the subnet. |
| name | Name of the subnet. |
| route\_table\_association\_ids | ID of the route table association, as a list with zero or one entry. |
<!-- END_TF_DOCS -->
