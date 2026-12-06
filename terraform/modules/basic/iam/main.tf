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
}
