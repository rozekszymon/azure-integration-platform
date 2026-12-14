# Connections

Declare who may do what with which resource; the role assignments follow. A connection has four parts:

| Part | Meaning | Example |
| --- | --- | --- |
| `from` | principal ID of the identity that connects | `azurerm_linux_function_app.billing.identity[0].principal_id` |
| `to` | resource ID of the target, the narrowest one that works | `azurerm_servicebus_topic.invoices.id` |
| `kind` | what the target is | `servicebus_topic` |
| `can` | what the identity may do with it | `send` |

The roles for each `kind` and `can` live in the [role catalogue](../role_catalogue/roles.json) (`connections`), next to
the list of roles the pipeline identity may assign. There is no role name to mistype and no key to fall back on:
what is not declared has no access.

## Usage

```hcl
module "connections" {
  source = "../../modules/basic/connections"

  connections = {
    orders_api_sends_orders = { from = azurerm_linux_web_app.orders_api.identity[0].principal_id, to = azurerm_servicebus_topic.orders.id, kind = "servicebus_topic", can = "send" }
    billing_receives_orders = { from = azurerm_linux_function_app.billing.identity[0].principal_id, to = azurerm_servicebus_subscription.orders_billing.id, kind = "servicebus_subscription", can = "receive" }
  }
}
```

`function_app_stack` takes the same map without `from` (its `connections` input): the app's own identity connects.

## Kinds

| `kind` | `can` | Roles |
| --- | --- | --- |
| `servicebus_topic` | `send` | Azure Service Bus Data Sender |
| `servicebus_queue` | `send`, `receive` | Azure Service Bus Data Sender, Azure Service Bus Data Receiver |
| `servicebus_subscription` | `receive` | Azure Service Bus Data Receiver |
| `eventgrid_topic` | `publish` | EventGrid Data Sender |
| `storage_container` | `read_write` | Storage Blob Data Contributor |
| `storage_queue` | `send` | Storage Queue Data Message Sender |
| `storage_account` | `host_functions` | Storage Blob Data Owner, Storage Queue Data Contributor, Storage Table Data Contributor |
| `key_vault` | `read_secrets` | Key Vault Secrets User |
| `application_insights` | `send_telemetry` | Monitoring Metrics Publisher |

Never declare `send` and `receive` "just in case": an app that only sends gets the Sender role, nothing else.

## Adding a new kind of component

1. Add the role to `roles` and the kind to `connections` in `roles.json`, in a pull request.
2. An Owner runs `scripts/setup/delegate-role-assignments.sh` again, so the pipeline identity may assign the new role.
3. Declare the connection. Switch off key access on the target (`local_auth_enabled = false`,
   `shared_access_key_enabled = false`), so the declared connection is the only way in.

An unknown `kind` or `can` fails at plan time, and so does a `principal_type` other than `Group` or `ServicePrincipal`.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| role\_catalogue | ../role_catalogue | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_role_assignment.connection](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| connections | Connections between identities and resources, keyed by a readable name (e.g. orders\_api\_sends\_orders). Kinds and what each allows are listed in the role catalogue (roles.json, connections). | <pre>map(object({<br/>    from           = string // Principal (object) ID of the identity that connects: a managed identity or a group<br/>    to             = string // Resource ID of the target: the narrowest one that works (a topic, not its namespace)<br/>    kind           = string // What the target is, e.g. servicebus_topic, eventgrid_topic, storage_container<br/>    can            = string // What the identity may do with it, e.g. send, receive, publish, read_write<br/>    principal_type = optional(string, "ServicePrincipal")<br/>    description    = optional(string)<br/>  }))</pre> | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| connections\_map | The declared connections without principal IDs (name => to, kind, can), e.g. for a diagram or a review of who talks to what. |
| role\_assignment\_ids | Map of "<connection name>/<role>" to role assignment ID. |
| roles | Map of connection name to the roles it was given. |
<!-- END_TF_DOCS -->
