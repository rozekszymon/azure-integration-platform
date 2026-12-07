// Private endpoint for one sub-resource of a PaaS service (blob, vault, namespace, sites, ...) with a
// DNS zone group, so Azure writes the A record into the private DNS zone and removes it on delete.

resource "azurerm_private_endpoint" "private_endpoint" {
  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  subnet_id                     = var.subnet_id
  custom_network_interface_name = var.network_interface_name != null ? var.network_interface_name : "${var.name}-nic"
  tags                          = var.tags

  private_service_connection {
    name                           = "${var.name}-connection"
    private_connection_resource_id = var.target_resource_id
    subresource_names              = [var.subresource_name]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = length(var.private_dns_zone_ids) == 0 ? [] : [1]

    content {
      name                 = "default"
      private_dns_zone_ids = var.private_dns_zone_ids
    }
  }
}
