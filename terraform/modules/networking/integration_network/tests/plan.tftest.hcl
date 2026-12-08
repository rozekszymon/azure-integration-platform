// Plans the network module on its own against a mocked azurerm provider: hub peering in both
// directions, forced tunnelling through a hub firewall, NSG rules and private DNS zones.
mock_provider "azurerm" {
  mock_data "azurerm_monitor_diagnostic_categories" {
    defaults = {
      log_category_types = ["NetworkSecurityGroupEvent"]
      metrics            = []
    }
  }
}

variables {
  name                = "vnet-integration-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-network-dev-weu"
  address_space       = ["10.20.0.0/22"]

  subnets = {
    apim = {
      address_prefixes = ["10.20.0.0/27"]
      delegation       = "Microsoft.Web/serverFarms" // API Management v2 tiers use VNet integration
      security_rules = {
        allow-https-inbound = {
          priority                = 100
          direction               = "Inbound"
          destination_port_ranges = ["443"]
        }
      }
    }
    app = {
      address_prefixes       = ["10.20.1.0/26"]
      delegation             = "Microsoft.Web/serverFarms"
      service_endpoints      = ["Microsoft.ServiceBus", "Microsoft.Storage"]
      route_through_firewall = true
    }
    private-endpoints = {
      address_prefixes = ["10.20.2.0/26"]
    }
  }

  private_dns_zones = ["key_vault", "service_bus", "blob"]
}

run "spoke_only" {
  command = plan

  assert {
    condition     = toset(keys(module.network_security_group)) == toset(["apim", "app", "private-endpoints"])
    error_message = "Every subnet gets its own NSG by default."
  }

  assert {
    condition     = module.subnet["app"].name == "snet-app"
    error_message = "Subnet names default to snet-<key>."
  }

  assert {
    condition     = length(module.route_table) == 0 && length(module.peering_to_hub) == 0
    error_message = "Without hub and firewall there is no route table and no peering."
  }

  assert {
    condition     = module.private_dns_zone["service_bus"].name == "privatelink.servicebus.windows.net"
    error_message = "Service keys must map to the Microsoft privatelink zone names."
  }
}

run "hub_and_firewall" {
  command = plan

  variables {
    hub = {
      virtual_network_id     = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualNetworks/vnet-hub"
      create_reverse_peering = true
    }
    firewall = {
      private_ip_address = "10.0.1.4"
    }
    private_dns_zone_virtual_network_links = {
      hub = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualNetworks/vnet-hub"
    }
  }

  assert {
    condition     = length(module.peering_to_hub) == 1 && length(module.peering_from_hub) == 1
    error_message = "Hub peering needs both directions when create_reverse_peering is true."
  }

  assert {
    condition     = module.peering_from_hub[0].name == "peer-hub-to-vnet-integration-dev-weu"
    error_message = "The reverse peering is named after the spoke."
  }

  assert {
    condition     = length(module.route_table) == 1
    error_message = "A firewall creates the route table."
  }

  assert {
    condition     = length(module.subnet["app"].route_table_association_ids) == 1 && length(module.subnet["apim"].route_table_association_ids) == 0
    error_message = "Only subnets with route_through_firewall use the firewall route table."
  }

  assert {
    condition     = toset(keys(module.private_dns_zone["blob"].virtual_network_link_ids)) == toset(["vnet-integration-dev-weu", "hub"])
    error_message = "Zones are linked to the spoke and to the extra VNets."
  }
}
