// Only roles and principal types from the role catalogue (basic/role_catalogue): the same limits as the
// condition on the pipeline identity, checked at plan time instead of failing at apply time.
module "role_catalogue" {
  source = "../role_catalogue"
}

resource "azurerm_role_assignment" "role_assignment" {
  // Keyed by list index to stay compatible with existing state. Prefer adding new entries at the end of the list.
  for_each = { for idx, role in var.roles : idx => role }

  scope                            = each.value.scope
  role_definition_name             = each.value.role_definition_id == null ? each.value.role_name : null
  role_definition_id               = each.value.role_definition_id
  principal_id                     = each.value.object_id
  principal_type                   = each.value.principal_type
  description                      = each.value.description
  condition                        = each.value.condition
  condition_version                = each.value.condition == null ? null : "2.0"
  skip_service_principal_aad_check = each.value.principal_type == "ServicePrincipal" ? true : null

  lifecycle {
    precondition {
      condition = (each.value.role_definition_id == null
        ? contains(module.role_catalogue.role_names, coalesce(each.value.role_name, "-"))
      : contains(module.role_catalogue.role_ids, lower(element(split("/", each.value.role_definition_id), -1))))
      error_message = "Role ${coalesce(each.value.role_name, each.value.role_definition_id, "-")} is not in the role catalogue (terraform/modules/basic/role_catalogue/roles.json). Add it there and to the pipeline identity's condition first."
    }
    precondition {
      condition     = contains(module.role_catalogue.principal_types, each.value.principal_type)
      error_message = "principal_type must be one of ${join(", ", module.role_catalogue.principal_types)}. Assign roles to groups, not to users."
    }
  }
}
