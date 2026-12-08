# Integration network (composite)

The spoke virtual network of an integration platform: a VNet, subnets from one map (delegation for VNet integration, service endpoints, one NSG per subnet with its rules), an optional route table that sends `0.0.0.0/0` to a hub firewall, privatelink DNS zones for the services you pick (linked to this VNet and to extra VNets such as the hub), and optional peering to a hub.

It supports both common ways of locking PaaS services to the network:

| Way | Subnets | Service side | Use when |
| --- | ------- | ------------ | -------- |
| Service endpoints | `app` with `service_endpoints` and the `Microsoft.Web/serverFarms` delegation | Service firewall allows the `app` subnet (`service_bus_network_rule_set`, `key_vault_network_acls`, `storage_network_rules`) | You want the simplest setup and the services may keep a public endpoint |
| Private endpoints | `app` (VNet integration) plus `private-endpoints` | Private endpoints with records in the zones of `private_dns_zone_ids`; public access off | Services must have no public endpoint, or on-premises clients need to reach them |

See [docs/networking.md](../../../../docs/networking.md) for the full picture and the diagram, and `terraform/examples/integration_platform` (`network_mode`) for both ways wired end to end.

Microsoft docs: [Hub-spoke network topology](https://learn.microsoft.com/azure/architecture/networking/architecture/hub-spoke), [Azure Functions networking options](https://learn.microsoft.com/azure/azure-functions/functions-networking-options), [Compare private endpoints and service endpoints](https://learn.microsoft.com/azure/virtual-network/vnet-integration-for-azure-services#compare-private-endpoints-and-service-endpoints).

## Usage

```hcl
module "network" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/composite/networking/integration_network?ref=main"

  name                = "vnet-integration-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-network-dev-weu"
  address_space       = ["10.20.0.0/22"]

  subnets = {
    app = {
      address_prefixes = ["10.20.0.0/26"]
      delegation       = "Microsoft.Web/serverFarms"
    }
    private-endpoints = {
      address_prefixes = ["10.20.0.64/26"]
    }
  }

  private_dns_zones = ["key_vault", "service_bus", "blob", "queue", "table", "sites"]

  // Optional: hub-spoke
  hub      = { virtual_network_id = var.hub_virtual_network_id }
  firewall = { private_ip_address = var.hub_firewall_private_ip }
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| network\_security\_group | ../../../basic/network/network_security_group | n/a |
| peering\_from\_hub | ../../../basic/network/virtual_network_peering | n/a |
| peering\_to\_hub | ../../../basic/network/virtual_network_peering | n/a |
| private\_dns\_zone | ../../../basic/network/private_dns_zone | n/a |
| resource\_group | ../../../basic/resource_group | n/a |
| route\_table | ../../../basic/network/route_table | n/a |
| subnet | ../../../basic/network/subnet | n/a |
| virtual\_network | ../../../basic/network/virtual_network | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| address\_space | Address ranges of the virtual network. Plan them with the hub owner so they do not overlap with other spokes or on-premises. | `list(string)` | n/a | yes |
| location | Azure region. | `string` | n/a | yes |
| name | Name of the virtual network, e.g. vnet-integration-dev-weu. Also the prefix of the NSG, route table and peering names. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the network. Created when create\_resource\_group is true. | `string` | n/a | yes |
| subnets | Subnets keyed by a short role name (app, private-endpoints, apim, ...). Keys must be static. | <pre>map(object({<br/>    address_prefixes                  = list(string)<br/>    name                              = optional(string)            // null: snet-<key><br/>    service_endpoints                 = optional(list(string), [])  // e.g. ["Microsoft.ServiceBus", "Microsoft.Storage", "Microsoft.KeyVault"]<br/>    delegation                        = optional(string)            // e.g. "Microsoft.Web/serverFarms" for Function App / Web App VNet integration<br/>    private_endpoint_network_policies = optional(string, "Enabled") // let the NSG apply to private endpoints in the subnet<br/>    default_outbound_access_enabled   = optional(bool)              // null keeps the Azure default<br/>    network_security_group_enabled    = optional(bool, true)        // one NSG per subnet<br/>    security_rules = optional(map(object({                          // rule name => rule, same shape as the network_security_group module<br/>      priority                     = number<br/>      direction                    = string<br/>      access                       = optional(string, "Allow")<br/>      protocol                     = optional(string, "Tcp")<br/>      description                  = optional(string)<br/>      source_port_ranges           = optional(list(string), ["*"])<br/>      destination_port_ranges      = optional(list(string), ["*"])<br/>      source_address_prefixes      = optional(list(string), ["*"])<br/>      destination_address_prefixes = optional(list(string), ["*"])<br/>    })), {})<br/>    route_through_firewall = optional(bool, false) // attach the 0.0.0.0/0 -> firewall route table<br/>  }))</pre> | n/a | yes |
| create\_resource\_group | Create resource\_group\_name. | `bool` | `false` | no |
| diagnostics\_enabled | Set to true when log\_analytics\_workspace\_id comes from a resource created in the same apply. Null means: enabled when the ID is set. | `bool` | `null` | no |
| dns\_servers | Custom DNS servers, e.g. the inbound endpoint of a DNS Private Resolver in the hub. Empty uses Azure DNS. | `list(string)` | `[]` | no |
| extra\_private\_dns\_zones | More zones as key => zone name, e.g. { event\_grid = "privatelink.eventgrid.azure.net" }. | `map(string)` | `{}` | no |
| firewall | Send outbound traffic (0.0.0.0/0) of the subnets with route\_through\_firewall to this firewall or appliance in the hub. Null creates no route table. | <pre>object({<br/>    private_ip_address            = string<br/>    bgp_route_propagation_enabled = optional(bool, false)<br/>    extra_routes = optional(map(object({<br/>      address_prefix         = string<br/>      next_hop_type          = string<br/>      next_hop_in_ip_address = optional(string)<br/>    })), {})<br/>  })</pre> | `null` | no |
| hub | Peer this network with a hub virtual network. Null skips peering. | <pre>object({<br/>    virtual_network_id     = string<br/>    use_remote_gateways    = optional(bool, false) // use the hub VPN / ExpressRoute gateway<br/>    create_reverse_peering = optional(bool, false) // also create hub -> spoke (same subscription, write access to the hub)<br/>  })</pre> | `null` | no |
| log\_analytics\_workspace\_id | Send VNet and NSG diagnostics to this workspace. Null disables diagnostics. | `string` | `null` | no |
| private\_dns\_zone\_virtual\_network\_links | Extra VNets to link every zone to, as link name => VNet ID (e.g. { hub = <hub VNet ID> } when the hub resolves DNS for on-premises clients). | `map(string)` | `{}` | no |
| private\_dns\_zones | Private DNS zones to create and link, by service: key\_vault, service\_bus, blob, queue, table, file, sites, cosmos\_sql, cosmos\_table, app\_configuration, api\_management. Leave empty when a central hub owns the zones. | `set(string)` | `[]` | no |
| tags | Tags for all resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| network\_security\_group\_ids | Subnet key => NSG ID. |
| private\_dns\_zone\_ids | Service key => private DNS zone ID (key\_vault, service\_bus, blob, ...). Pass the map as private\_endpoint.private\_dns\_zone\_ids. |
| resource\_group\_name | Resource group of the network. |
| route\_table\_id | ID of the firewall route table, or null. |
| subnet\_ids | Subnet key => subnet ID. Pass these to function\_app\_stack (integration\_subnet\_id, private\_endpoint.subnet\_id) and to service firewalls. |
| virtual\_network\_id | ID of the virtual network. |
| virtual\_network\_name | Name of the virtual network. |
<!-- END_TF_DOCS -->
