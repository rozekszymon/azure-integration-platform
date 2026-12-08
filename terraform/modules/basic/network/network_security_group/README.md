# Network security group

Creates a network security group with its rules as separate `azurerm_network_security_rule` resources keyed by rule name, so one rule change touches one rule. Ports and address prefixes are lists; a list with one entry is sent as the single value. Optional diagnostics send NSG event and rule counter logs to Log Analytics. Associate the NSG with a subnet through the [subnet](../subnet) module.

Microsoft docs: [Network security groups](https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview), [Service tags](https://learn.microsoft.com/azure/virtual-network/service-tags-overview).

## Usage

```hcl
module "nsg" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/network/network_security_group?ref=main"

  name                = "nsg-integration-dev-weu-apim"
  location            = "westeurope"
  resource_group_name = "rg-network-dev-weu"

  security_rules = {
    allow-https-inbound = {
      priority                = 100
      direction               = "Inbound"
      destination_port_ranges = ["443"]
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
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_network_security_group.network_security_group](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_group) | resource |
| [azurerm_network_security_rule.rule](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_security_rule) | resource |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | Azure region. | `string` | n/a | yes |
| name | Name of the network security group. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the network security group. | `string` | n/a | yes |
| diagnostics\_enabled | Set to true when log\_analytics\_workspace\_id comes from a resource created in the same apply. Null means: enabled when the ID is set. | `bool` | `null` | no |
| log\_analytics\_workspace\_id | Send NSG event and rule counter logs to this workspace. Null disables diagnostics. | `string` | `null` | no |
| security\_rules | Rules keyed by rule name. The default rules Azure adds (allow VNet and load balancer, deny the rest inbound) always apply after these. | <pre>map(object({<br/>    priority                     = number // 100-4096, lower wins<br/>    direction                    = string // Inbound or Outbound<br/>    access                       = optional(string, "Allow")<br/>    protocol                     = optional(string, "Tcp") // Tcp, Udp, Icmp, Esp, Ah or *<br/>    description                  = optional(string)<br/>    source_port_ranges           = optional(list(string), ["*"])<br/>    destination_port_ranges      = optional(list(string), ["*"])<br/>    source_address_prefixes      = optional(list(string), ["*"]) // CIDRs or service tags such as VirtualNetwork, AzureLoadBalancer, ApiManagement<br/>    destination_address_prefixes = optional(list(string), ["*"])<br/>  }))</pre> | `{}` | no |
| tags | Tags for the network security group. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | ID of the network security group. |
| name | Name of the network security group. |
| rule\_ids | Rule name => rule ID. |
<!-- END_TF_DOCS -->
