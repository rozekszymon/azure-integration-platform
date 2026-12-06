resource "azurerm_resource_group" "resource_group" {
  name     = var.name
  location = var.location
  tags     = var.tags
}

resource "azurerm_management_lock" "resource-group-readonly" {
  count = var.readonly == false ? 0 : 1

  name       = "resource-group-readonly"
  scope      = azurerm_resource_group.resource_group.id
  lock_level = "ReadOnly"
  notes      = "The Resource Group and its resources are read-only."
}

resource "azurerm_management_lock" "resource-group-cannotdelete" {
  count = var.cannotdelete == false ? 0 : 1

  name       = "resource-group-cannotdelete"
  scope      = azurerm_resource_group.resource_group.id
  lock_level = "CanNotDelete"
  notes      = "The Resource Group and its resources cannot be deleted."
}
