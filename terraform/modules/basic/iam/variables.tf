variable "roles" {
  type = list(object({
    name               = optional(string) // Free-form label, only for readability of your configuration.
    object_id          = string
    role_name          = optional(string)
    role_definition_id = optional(string)
    principal_type     = string // Group or ServicePrincipal (role catalogue), never User
    scope              = string
    description        = optional(string)
    condition          = optional(string) // ABAC condition, version 2.0
  }))
  description = "List of role assignments. Set either role_name (a role from the role catalogue) or role_definition_id (the GUID of a catalogue role, plain or as a full ID)."

  validation {
    condition     = alltrue([for role in var.roles : (role.role_name == null) != (role.role_definition_id == null)])
    error_message = "Each role must set exactly one of role_name or role_definition_id."
  }
}
