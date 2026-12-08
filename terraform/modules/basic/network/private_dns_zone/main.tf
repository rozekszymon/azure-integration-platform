// Private DNS zone (e.g. privatelink.servicebus.windows.net) linked to the virtual networks that must
// resolve private endpoint addresses through it.

resource "azurerm_private_dns_zone" "zone" {
  name                = var.name
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "link" {
  for_each = var.virtual_network_links

  name                 = each.key
  private_dns_zone_id  = azurerm_private_dns_zone.zone.id
  virtual_network_id   = each.value.virtual_network_id
  registration_enabled = each.value.registration_enabled
  resolution_policy    = each.value.resolution_policy
  tags                 = var.tags
}
