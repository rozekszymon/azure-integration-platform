# Virtual network

Creates one virtual network with optional custom DNS servers, DDoS Network Protection, virtual network encryption and diagnostics. Subnets are not inline: create them with the [subnet](../subnet) module, so adding a subnet never rewrites the VNet and different layers can own their own subnets.

Microsoft docs: [What is Azure Virtual Network?](https://learn.microsoft.com/azure/virtual-network/virtual-networks-overview), [Name resolution for resources in Azure virtual networks](https://learn.microsoft.com/azure/virtual-network/virtual-networks-name-resolution-for-vms-and-role-instances).

## Usage

```hcl
module "virtual_network" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/network/virtual_network?ref=main"

  name                = "vnet-integration-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-network-dev-weu"
  address_space       = ["10.20.0.0/22"]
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
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_virtual_network.virtual_network](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/virtual_network) | resource |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| address\_space | Address ranges of the virtual network in CIDR notation, e.g. ["10.10.0.0/22"]. Must not overlap with peered networks. | `list(string)` | n/a | yes |
| location | Azure region. | `string` | n/a | yes |
| name | Name of the virtual network. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the virtual network. | `string` | n/a | yes |
| ddos\_protection\_plan | Attach a DDoS Network Protection plan. An object, so the plan can be created in the same apply. | <pre>object({<br/>    id = string<br/>  })</pre> | `null` | no |
| diagnostics\_enabled | Set to true when log\_analytics\_workspace\_id comes from a resource created in the same apply. Null means: enabled when the ID is set. | `bool` | `null` | no |
| dns\_servers | Custom DNS servers, e.g. a DNS Private Resolver inbound endpoint or a firewall DNS proxy in the hub. Empty uses Azure DNS (168.63.129.16). | `list(string)` | `[]` | no |
| encryption\_enforcement | Turn on virtual network encryption: AllowUnencrypted or DropUnencrypted. Null leaves encryption off. | `string` | `null` | no |
| flow\_timeout\_in\_minutes | Flow timeout for connection tracking (4-30 minutes). Null leaves it off. | `number` | `null` | no |
| log\_analytics\_workspace\_id | Send diagnostics to this Log Analytics workspace. Null disables diagnostics. | `string` | `null` | no |
| tags | Tags for the virtual network. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| address\_space | Address ranges of the virtual network. |
| id | ID of the virtual network. |
| name | Name of the virtual network. |
| resource\_group\_name | Resource group of the virtual network (subnets must be created in the same one). |
<!-- END_TF_DOCS -->
