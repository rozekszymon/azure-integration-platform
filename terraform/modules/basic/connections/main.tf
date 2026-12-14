// Declared connections: say who may do what with which resource, and the role assignments follow.
// The roles come from the role catalogue (basic/role_catalogue), so there is no role name to get wrong
// and no access key to fall back on: a connection that is not declared here has no access.
module "role_catalogue" {
  source = "../role_catalogue"
}

locals {
  // One assignment per role the connection takes, e.g. the Functions host needs three on its storage account.
  assignments = merge([
    for name, connection in var.connections : {
      for role in try(module.role_catalogue.connections[connection.kind][connection.can], []) :
      "${name}/${role}" => merge(connection, { role = role })
    }
  ]...)
}

resource "azurerm_role_assignment" "connection" {
  for_each = local.assignments

  scope                            = each.value.to
  role_definition_name             = each.value.role
  principal_id                     = each.value.from
  principal_type                   = each.value.principal_type
  description                      = each.value.description
  skip_service_principal_aad_check = each.value.principal_type == "ServicePrincipal" ? true : null

  lifecycle {
    precondition {
      condition     = contains(module.role_catalogue.principal_types, each.value.principal_type)
      error_message = "principal_type must be one of ${join(", ", module.role_catalogue.principal_types)}. Connect groups and workload identities, not users."
    }
  }
}
