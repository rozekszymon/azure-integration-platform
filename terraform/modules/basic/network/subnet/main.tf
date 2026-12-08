// One subnet with its optional NSG and route table association. Service endpoints and a delegation
// are plain lists/objects; the associations take objects so they can point at resources created in
// the same apply.

locals {
  // Actions Azure adds by itself for the common delegations; listing them avoids a diff on every plan.
  delegation_actions = {
    "Microsoft.Web/serverFarms"                   = ["Microsoft.Network/virtualNetworks/subnets/action"]
    "Microsoft.App/environments"                  = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    "Microsoft.ContainerInstance/containerGroups" = ["Microsoft.Network/virtualNetworks/subnets/action"]
  }
}

resource "azurerm_subnet" "subnet" {
  name                              = var.name
  resource_group_name               = var.resource_group_name
  virtual_network_name              = var.virtual_network_name
  address_prefixes                  = var.address_prefixes
  default_outbound_access_enabled   = var.default_outbound_access_enabled
  private_endpoint_network_policies = var.private_endpoint_network_policies

  dynamic "service_endpoint" {
    for_each = toset(var.service_endpoints)

    content {
      service = service_endpoint.value
    }
  }

  dynamic "delegation" {
    for_each = var.delegation == null ? [] : [var.delegation]

    content {
      name = replace(delegation.value.service_name, "/", ".")

      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions != null ? delegation.value.actions : lookup(local.delegation_actions, delegation.value.service_name, null)
      }
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "network_security_group" {
  count = var.network_security_group == null ? 0 : 1

  subnet_id                 = azurerm_subnet.subnet.id
  network_security_group_id = var.network_security_group.id
}

resource "azurerm_subnet_route_table_association" "route_table" {
  count = var.route_table == null ? 0 : 1

  subnet_id      = azurerm_subnet.subnet.id
  route_table_id = var.route_table.id
}
