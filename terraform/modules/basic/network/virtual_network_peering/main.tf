// One direction of a VNet peering. A working peering needs both directions: call the module once in
// each network (hub -> spoke and spoke -> hub), usually from the pipeline that owns that network.

resource "azurerm_virtual_network_peering" "peering" {
  name                         = var.name
  resource_group_name          = var.resource_group_name
  virtual_network_name         = var.virtual_network_name
  remote_virtual_network_id    = var.remote_virtual_network_id
  allow_virtual_network_access = var.allow_virtual_network_access
  allow_forwarded_traffic      = var.allow_forwarded_traffic
  allow_gateway_transit        = var.allow_gateway_transit
  use_remote_gateways          = var.use_remote_gateways
}
