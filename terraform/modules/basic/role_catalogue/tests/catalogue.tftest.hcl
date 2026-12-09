run "only_data_roles_and_no_users" {
  command = plan

  assert {
    condition     = length(output.role_names) == length(output.role_ids)
    error_message = "Every role needs a definition GUID."
  }

  assert {
    condition = length(setintersection(output.role_names, [
      "Owner", "Contributor", "User Access Administrator", "Role Based Access Control Administrator",
    ])) == 0
    error_message = "The catalogue must never contain a role that can assign roles or manage resources."
  }

  assert {
    condition     = !contains(output.principal_types, "User")
    error_message = "Roles go to groups and service principals only."
  }
}
