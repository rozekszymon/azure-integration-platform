variable "connections" {
  type = map(object({
    from           = string // Principal (object) ID of the identity that connects: a managed identity or a group
    to             = string // Resource ID of the target: the narrowest one that works (a topic, not its namespace)
    kind           = string // What the target is, e.g. servicebus_topic, eventgrid_topic, storage_container
    can            = string // What the identity may do with it, e.g. send, receive, publish, read_write
    principal_type = optional(string, "ServicePrincipal")
    description    = optional(string)
  }))
  description = "Connections between identities and resources, keyed by a readable name (e.g. orders_api_sends_orders). Kinds and what each allows are listed in the role catalogue (roles.json, connections)."

  validation {
    condition = alltrue([
      for c in values(var.connections) : !startswith(c.kind, "servicebus_") ||
      can(regex(module.role_catalogue.service_bus_scope_patterns[c.kind], c.to))
    ])
    error_message = "Use the full Service Bus entity ID matching the connection kind. Namespace scopes are prohibited."
  }

  validation {
    condition = alltrue([
      for connection in values(var.connections) :
      can(jsondecode(file("${path.module}/../role_catalogue/roles.json")).connections[connection.kind][connection.can])
    ])
    error_message = "Unknown kind or action. Each connection needs a kind and a can from the role catalogue (terraform/modules/basic/role_catalogue/roles.json, connections). Add a new one there, and to the pipeline identity's condition, first."
  }
}
