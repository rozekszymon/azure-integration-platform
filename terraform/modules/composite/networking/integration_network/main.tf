// Integration network: the spoke virtual network of an integration platform.
//
//   virtual network  address space, optional custom DNS (hub resolver / firewall DNS proxy)
//   subnets          one map: delegation (VNet integration), service endpoints, NSG, route table
//   NSGs             one per subnet (opt out per subnet), rules from the same map
//   route table      optional 0.0.0.0/0 to a hub firewall, attached to the subnets that ask for it
//   private DNS      privatelink zones for the services you pick, linked to this VNet (+ extra VNets)
//   hub peering      optional spoke -> hub, and hub -> spoke when this pipeline may write to the hub
//
// It supports both ways of locking PaaS services to the network:
//   service endpoints  subnet service_endpoints + the service firewall allows that subnet
//   private endpoints  a private endpoint subnet + the private DNS zones (see the private_endpoint module)

locals {
  resource_group_name = var.create_resource_group ? module.resource_group[0].name : var.resource_group_name

  // Private DNS zone per service (Azure public cloud), from
  // https://learn.microsoft.com/azure/private-link/private-endpoint-dns
  known_private_dns_zones = {
    key_vault         = "privatelink.vaultcore.azure.net"
    service_bus       = "privatelink.servicebus.windows.net" // also Event Hubs and Relay
    blob              = "privatelink.blob.core.windows.net"
    queue             = "privatelink.queue.core.windows.net"
    table             = "privatelink.table.core.windows.net"
    file              = "privatelink.file.core.windows.net"
    sites             = "privatelink.azurewebsites.net" // Function Apps and Web Apps (the scm record lands in the same zone)
    cosmos_sql        = "privatelink.documents.azure.com"
    cosmos_table      = "privatelink.table.cosmos.azure.com"
    app_configuration = "privatelink.azconfig.io"
    api_management    = "privatelink.azure-api.net"
  }

  private_dns_zones = merge(
    { for key in var.private_dns_zones : key => local.known_private_dns_zones[key] },
    var.extra_private_dns_zones,
  )

  // Links per zone: this VNet always, plus the extra VNets (e.g. the hub that runs the DNS resolver).
  private_dns_zone_links = merge(
    { (var.name) = { virtual_network_id = module.virtual_network.id } },
    { for name, id in var.private_dns_zone_virtual_network_links : name => { virtual_network_id = id } },
  )

  nsg_subnets         = { for name, subnet in var.subnets : name => subnet if subnet.network_security_group_enabled }
  route_table_enabled = var.firewall != null
}

module "resource_group" {
  source = "../../../basic/resource_group"
  count  = var.create_resource_group ? 1 : 0

  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

module "virtual_network" {
  source = "../../../basic/network/virtual_network"

  name                       = var.name
  location                   = var.location
  resource_group_name        = local.resource_group_name
  address_space              = var.address_space
  dns_servers                = var.dns_servers
  log_analytics_workspace_id = var.log_analytics_workspace_id
  diagnostics_enabled        = var.diagnostics_enabled
  tags                       = var.tags
}

module "network_security_group" {
  source   = "../../../basic/network/network_security_group"
  for_each = local.nsg_subnets

  name                       = "nsg-${var.name}-${each.key}"
  location                   = var.location
  resource_group_name        = local.resource_group_name
  security_rules             = each.value.security_rules
  log_analytics_workspace_id = var.log_analytics_workspace_id
  diagnostics_enabled        = var.diagnostics_enabled
  tags                       = var.tags
}

module "route_table" {
  source = "../../../basic/network/route_table"
  count  = local.route_table_enabled ? 1 : 0

  name                          = "rt-${var.name}"
  location                      = var.location
  resource_group_name           = local.resource_group_name
  bgp_route_propagation_enabled = var.firewall.bgp_route_propagation_enabled
  tags                          = var.tags

  routes = merge(
    {
      default-to-firewall = {
        address_prefix         = "0.0.0.0/0"
        next_hop_type          = "VirtualAppliance"
        next_hop_in_ip_address = var.firewall.private_ip_address
      }
    },
    var.firewall.extra_routes,
  )
}

module "subnet" {
  source   = "../../../basic/network/subnet"
  for_each = var.subnets

  name                              = each.value.name != null ? each.value.name : "snet-${each.key}"
  resource_group_name               = local.resource_group_name
  virtual_network_name              = module.virtual_network.name
  address_prefixes                  = each.value.address_prefixes
  service_endpoints                 = each.value.service_endpoints
  delegation                        = each.value.delegation == null ? null : { service_name = each.value.delegation }
  private_endpoint_network_policies = each.value.private_endpoint_network_policies
  default_outbound_access_enabled   = each.value.default_outbound_access_enabled
  network_security_group            = each.value.network_security_group_enabled ? { id = module.network_security_group[each.key].id } : null
  route_table                       = each.value.route_through_firewall && local.route_table_enabled ? { id = module.route_table[0].id } : null
}

module "private_dns_zone" {
  source   = "../../../basic/network/private_dns_zone"
  for_each = local.private_dns_zones

  name                  = each.value
  resource_group_name   = local.resource_group_name
  virtual_network_links = local.private_dns_zone_links
  tags                  = var.tags
}

// MARK: hub peering

module "peering_to_hub" {
  source = "../../../basic/network/virtual_network_peering"
  count  = var.hub == null ? 0 : 1

  name                      = "peer-${var.name}-to-hub"
  resource_group_name       = local.resource_group_name
  virtual_network_name      = module.virtual_network.name
  remote_virtual_network_id = var.hub.virtual_network_id
  allow_forwarded_traffic   = true
  use_remote_gateways       = var.hub.use_remote_gateways
}

// Only when the hub is in the same subscription and this pipeline may write to it. Otherwise the hub
// owner adds its side, or you call the virtual_network_peering module with a provider for the hub.
module "peering_from_hub" {
  source = "../../../basic/network/virtual_network_peering"
  count  = var.hub == null ? 0 : (var.hub.create_reverse_peering ? 1 : 0)

  name                      = "peer-hub-to-${var.name}"
  resource_group_name       = split("/", var.hub.virtual_network_id)[4]
  virtual_network_name      = split("/", var.hub.virtual_network_id)[8]
  remote_virtual_network_id = module.virtual_network.id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = var.hub.use_remote_gateways
}
