# Function App stack (composite)

Application layer: one Linux Function App with everything it owns and everything it may use. Owns: storage account (+ tables), optional own resource group, optional App Service plan (or reuse the workload plan), optional dedicated RBAC Key Vault (deny by default, purge protection on), optional dedicated Application Insights, system-assigned identity. Uses, with least-privilege roles: a Key Vault (Secrets User), Service Bus topics it publishes to (Data Sender per topic) and its own topic subscriptions with filters (Data Receiver per subscription). Sets `KeyVaultUri`, `ServiceBusConnection__fullyQualifiedNamespace` and `TableStorage__ServiceUri`, so the app needs no connection strings, and `SCM_DO_BUILD_DURING_DEPLOYMENT=false` plus `ENABLE_ORYX_BUILD=false`, because pipelines deploy already built packages.

Optional integrations are objects rather than plain IDs, so whether they are set is known at plan time even when the IDs are created in the same apply. Use `topic_id` / `sender_topic_ids` for topics created in the same apply.

## Usage

```hcl
module "function_app_stack" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/composite/function_app_stack?ref=main"

  location                 = "westeurope"
  create_resource_group    = true
  resource_group_name      = module.naming.application.resource_group
  function_app_name        = module.naming.application.function_app
  storage_account_name     = module.naming.application.storage_account
  existing_service_plan_id = module.workload.service_plan_id
  storage_tables           = ["processedorders"] // the host's identity already has Storage Table Data Contributor

  application_insights_name  = module.naming.application.application_insights
  log_analytics_workspace_id = module.landing_zone.log_analytics_workspace_id
  diagnostics_enabled        = true

  dedicated_key_vault = {
    name            = module.naming.application.key_vault
    secret_officers = ["<dev-team-group-object-id>"]
  }

  // Anything else it talks to: the exact data role comes from the role catalogue, scoped to that one resource.
  connections = {
    sends_invoices = { to = module.landing_zone.service_bus_queue_ids["invoices"], kind = "servicebus_queue", can = "send" }
  }

  service_bus = {
    namespace_id              = module.landing_zone.service_bus_namespace_id
    fully_qualified_namespace = module.landing_zone.service_bus_fully_qualified_namespace
    sender_topics             = ["invoices"]
    subscriptions = {
      "orders-subscriber" = {
        topic_name       = "orders"
        sql_filter_query = "source = 'webshop'"
      }
    }
  }
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

Secrets: prefer none. When Terraform must write one (a key of an external API), list its name in
`key_vault_secret_names` and pass the value through the ephemeral `key_vault_secret_values`: it is written with
`value_wo` and never reaches the plan file or the state (Terraform >= 1.11). Only then does the deployer get Key
Vault Secrets Officer on the vault.

The Functions host reaches its storage with the app's managed identity (`AzureWebJobsStorage__accountName`), with
Shared Key off on Dedicated plans; Consumption and Elastic Premium keep Shared Key for their Azure Files content
share. A root module that refreshes the storage data plane then needs `storage_use_azuread = true` in the `azurerm`
provider, or `features { storage { data_plane_available = false } }` as in the example. The SCM (Kudu) site follows
the app's access restrictions unless you give it its own (`scm_use_main_ip_restriction = false`).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.11 |
| azapi | >= 2.12, < 3.0 |
| azurerm | >= 5.0, < 6.0 |
| time | >= 0.12, < 1.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azapi | >= 2.12, < 3.0 |
| azurerm | >= 5.0, < 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| application\_insights | ../../basic/application_insights | n/a |
| connections | ../../basic/connections | n/a |
| function\_app | ../../basic/function_app_linux | n/a |
| key\_vault | ../../basic/key_vault | n/a |
| private\_endpoint | ../../basic/network/private_endpoint | n/a |
| resource\_group | ../../basic/resource_group | n/a |
| role\_catalogue | ../../basic/role_catalogue | n/a |
| service\_bus\_subscription | ../../basic/service_bus_subscription | n/a |
| service\_plan | ../../basic/service_plan | n/a |
| storage\_account | ../../basic/storage_account_public | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azapi_resource.table](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |
| [azurerm_key_vault_secret.secret](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/key_vault_secret) | resource |
| [azurerm_role_assignment.key_vault_secrets_user](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.service_bus_receiver](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.service_bus_sender](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.storage](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| function\_app\_name | Name of the Function App (globally unique). | `string` | n/a | yes |
| location | Azure region. | `string` | n/a | yes |
| resource\_group\_name | Resource group of the application. Created when create\_resource\_group is true. | `string` | n/a | yes |
| storage\_account\_name | Name of the backend storage account (3-24 lowercase letters and digits, globally unique). | `string` | n/a | yes |
| always\_on | Keep the app loaded. Null turns it on for Dedicated plans (B, S, P SKUs) and off for Consumption (Y1) and Elastic Premium (EP*), which scale on their own. On a Dedicated plan without Always On the host goes idle and non-HTTP triggers such as Service Bus do not wake it. | `bool` | `null` | no |
| app\_settings | Extra app settings. They override the settings this module adds. | `map(string)` | `{}` | no |
| application\_insights\_connection\_string | Application Insights connection string (e.g. from the monitoring composite). | `string` | `null` | no |
| application\_insights\_name | Create a dedicated Application Insights with this name on log\_analytics\_workspace\_id. Null uses application\_insights\_connection\_string instead. | `string` | `null` | no |
| application\_stack | Runtime stack of the Function App. | <pre>object({<br/>    dotnet_version              = optional(string)<br/>    use_dotnet_isolated_runtime = optional(bool)<br/>    python_version              = optional(string)<br/>    node_version                = optional(string)<br/>    java_version                = optional(string)<br/>    powershell_core_version     = optional(string)<br/>  })</pre> | <pre>{<br/>  "dotnet_version": "10.0",<br/>  "use_dotnet_isolated_runtime": true<br/>}</pre> | no |
| connections | Other resources this app talks to with its own identity. The exact data roles come from the role catalogue (basic/connections). Its own storage, Key Vault, topics and subscriptions are wired already. | <pre>map(object({<br/>    to          = string // resource ID of the target, the narrowest one that works<br/>    kind        = string // e.g. servicebus_queue, storage_container, eventgrid_topic (role catalogue, connections)<br/>    can         = string // e.g. send, receive, read_write, publish<br/>    description = optional(string)<br/>  }))</pre> | `{}` | no |
| create\_resource\_group | Create resource\_group\_name (one resource group per application). | `bool` | `false` | no |
| dedicated\_key\_vault | Create a Key Vault (RBAC) for this app only. The app gets Secrets User and secret\_officers (groups) get Secrets Officer; the deployer gets Secrets Officer only when key\_vault\_secret\_names is not empty. network\_acls null denies everything except trusted Azure services. | <pre>object({<br/>    name                          = string<br/>    purge_protection_enabled      = optional(bool, true)<br/>    soft_delete_retention_days    = optional(number, 90)<br/>    secret_officers               = optional(list(string), []) // e.g. the dev team group, gets "Key Vault Secrets Officer"<br/>    public_network_access_enabled = optional(bool, true)<br/>    network_acls = optional(object({<br/>      bypass                     = optional(string, "AzureServices")<br/>      default_action             = optional(string, "Deny")<br/>      ip_rules                   = optional(list(string), [])<br/>      virtual_network_subnet_ids = optional(list(string), [])<br/>    }))<br/>  })</pre> | `null` | no |
| diagnostics\_enabled | Set to true when log\_analytics\_workspace\_id comes from a resource created in the same apply. Null means: enabled when the ID is set. | `bool` | `null` | no |
| existing\_service\_plan\_id | ID of an existing plan (e.g. workload\_base output). Used when service\_plan\_name is null. | `string` | `null` | no |
| existing\_service\_plan\_sku | SKU of existing\_service\_plan\_id (e.g. workload\_base sku\_name), used to pick the always\_on default. Null assumes a Dedicated plan. | `string` | `null` | no |
| extra\_storage\_roles | Extra roles for the app on its storage account, e.g. ["Storage Table Data Contributor"]. | `list(string)` | `[]` | no |
| integration\_subnet\_id | Subnet for regional VNet integration. Also routes all outbound traffic through the VNet. | `string` | `null` | no |
| ip\_restriction\_default\_action | Action for public traffic that matches no ip\_restrictions rule: Allow or Deny. Null means Deny when ip\_restrictions is set, else Allow. Private endpoint traffic is not subject to access restrictions, so Deny without rules makes the app reachable only through its private endpoint. | `string` | `null` | no |
| ip\_restrictions | Inbound access restrictions. | <pre>list(object({<br/>    ip_address                = optional(string),<br/>    service_tag               = optional(string),<br/>    virtual_network_subnet_id = optional(string),<br/>    name                      = optional(string),<br/>    priority                  = optional(number),<br/>    action                    = optional(string),<br/>    headers = optional(list(object({<br/>      x_azure_fdid      = optional(list(string)),<br/>      x_fd_health_probe = optional(list(string)),<br/>      x_forwarded_for   = optional(list(string)),<br/>      x_forwarded_host  = optional(list(string))<br/>    })))<br/>  }))</pre> | `[]` | no |
| key\_vault | Existing RBAC Key Vault the app reads. Grants "Key Vault Secrets User" and sets KeyVaultUri. Use this or dedicated\_key\_vault. | <pre>object({<br/>    id  = string<br/>    uri = string<br/>  })</pre> | `null` | no |
| key\_vault\_secret\_names | Names of the secrets Terraform writes into the app's Key Vault, e.g. ["ExternalApi--ClientSecret"] (.NET style Section--Key). Prefer no secrets at all: a connection with a managed identity needs none. The values come from key\_vault\_secret\_values. | `list(string)` | `[]` | no |
| key\_vault\_secret\_values | Secret values by name, for key\_vault\_secret\_names. Ephemeral and written with value\_wo: the values never reach the plan file or the state. Pass them again at apply time (TF\_VAR\_...). | `map(string)` | `{}` | no |
| key\_vault\_secrets\_version | Raise by one to write new values of key\_vault\_secret\_values (rotation). Write-only values are only sent when this changes. | `number` | `1` | no |
| log\_analytics\_workspace\_id | Send Function App diagnostics to this workspace. Null disables diagnostics. | `string` | `null` | no |
| private\_endpoint | Private endpoints for the app (sites), its storage sub-resources and its dedicated Key Vault in subnet\_id, with DNS records in the matching zones. Outbound traffic still needs integration\_subnet\_id. Null creates none. | <pre>object({<br/>    subnet_id            = string<br/>    private_dns_zone_ids = optional(map(string), {}) // service key => zone ID: sites, blob, queue, table, key_vault (integration_network output)<br/>    function_app         = optional(bool, true)      // inbound to the app (sites)<br/>    storage              = optional(list(string), ["blob", "queue", "table"])<br/>    key_vault            = optional(bool, true) // only for dedicated_key_vault<br/>  })</pre> | `null` | no |
| public\_network\_access\_enabled | Allow inbound public access to the Function App. With false, only the private endpoint (and the SCM site through it) is reachable, so deployments need a self-hosted agent in the network. | `bool` | `true` | no |
| scm\_ip\_restriction\_default\_action | Action for SCM traffic that matches no scm\_ip\_restrictions rule: Allow or Deny. Null uses the app's default action. | `string` | `null` | no |
| scm\_ip\_restrictions | Access restrictions of the SCM (Kudu) site, used when scm\_use\_main\_ip\_restriction is false. | <pre>list(object({<br/>    ip_address                = optional(string),<br/>    service_tag               = optional(string),<br/>    virtual_network_subnet_id = optional(string),<br/>    name                      = optional(string),<br/>    priority                  = optional(number),<br/>    action                    = optional(string),<br/>    headers = optional(list(object({<br/>      x_azure_fdid      = optional(list(string)),<br/>      x_fd_health_probe = optional(list(string)),<br/>      x_forwarded_for   = optional(list(string)),<br/>      x_forwarded_host  = optional(list(string))<br/>    })))<br/>  }))</pre> | `[]` | no |
| scm\_use\_main\_ip\_restriction | Apply the app's access restrictions to the SCM (Kudu) site too. Set to false to give the SCM site its own rules (scm\_ip\_restrictions, scm\_ip\_restriction\_default\_action). | `bool` | `true` | no |
| service\_bus | Shared Service Bus the app uses with its managed identity. Creates the app's own topic subscriptions and least-privilege role assignments, and sets ServiceBusConnection\_\_fullyQualifiedNamespace. Null skips it. | <pre>object({<br/>    namespace_id              = string<br/>    fully_qualified_namespace = string                     // <name>.servicebus.windows.net<br/>    sender_topics             = optional(list(string), []) // names of topics the app publishes to: Data Sender on each topic<br/>    sender_topic_ids          = optional(map(string), {})  // same, as name => topic ID, for topics created in the same apply<br/>    subscriptions = optional(map(object({<br/>      topic_name                                = optional(string) // topic that already exists in the namespace<br/>      topic_id                                  = optional(string) // or the topic ID, for a topic created in the same apply<br/>      sql_filter_query                          = optional(string)<br/>      requires_session                          = optional(bool, false)<br/>      max_delivery_count                        = optional(number, 10)<br/>      lock_duration                             = optional(string, "PT1M")<br/>      dead_lettering_on_message_expiration      = optional(bool, true)<br/>      dead_lettering_on_filter_evaluation_error = optional(bool, true)<br/>      batched_operations_enabled                = optional(bool, true)<br/>    })), {}) // subscriptions the app owns on existing topics: Data Receiver on each subscription<br/>  })</pre> | `null` | no |
| service\_plan\_name | Create a service plan with this name. Leave null and set existing\_service\_plan\_id to reuse a plan. | `string` | `null` | no |
| service\_plan\_sku | SKU of the plan created with service\_plan\_name, e.g. EP1 (Elastic Premium) or B1/P0v3 (Dedicated). Y1 (Linux Consumption) still works, but Microsoft retires it on 30 September 2028. | `string` | `null` | no |
| storage\_diagnostic\_logs\_enabled | Also send the blob, queue and table resource logs of the app's storage to the workspace. Metrics are always sent with diagnostics; the logs are off by default because the Functions host polls its storage all the time, which makes them large. | `bool` | `false` | no |
| storage\_network\_rules | Storage firewall. Lock the storage to the integration subnet (service endpoints) or deny all and use private\_endpoint. Null leaves it open. | <pre>object({<br/>    default_action             = optional(string, "Deny")<br/>    bypass                     = optional(list(string), ["AzureServices"])<br/>    ip_rules                   = optional(list(string), [])<br/>    virtual_network_subnet_ids = optional(list(string), []) // e.g. the integration subnet with the Microsoft.Storage service endpoint<br/>  })</pre> | `null` | no |
| storage\_public\_network\_access | Public network access of the app's storage account: Enabled or Disabled. Keep Enabled with storage\_network\_rules for the service endpoint setup. | `string` | `"Enabled"` | no |
| storage\_replication\_type | Replication of the backend storage account. | `string` | `"LRS"` | no |
| storage\_shared\_access\_key\_enabled | Keep Shared Key access on the storage account when storage\_uses\_managed\_identity is true. Null turns it off for Dedicated plans and keeps it for Consumption (Y1) and Elastic Premium (EP*), whose Azure Files content share has no managed identity support. Root modules that refresh the storage data plane need storage\_use\_azuread = true in the azurerm provider, or features { storage { data\_plane\_available = false } }. | `bool` | `null` | no |
| storage\_tables | Tables to create in the app's storage account. Adds the TableStorage\_\_ServiceUri app setting. | `list(string)` | `[]` | no |
| storage\_uses\_managed\_identity | Connect to the backend storage (AzureWebJobsStorage) with the system-assigned identity instead of an access key. Adds Storage Blob Data Owner, Storage Queue Data Contributor and Storage Table Data Contributor on the account. Set to false to keep the old access key connection. | `bool` | `true` | no |
| tags | Tags for all resources. | `map(string)` | `{}` | no |
| user\_assigned\_identity\_ids | Extra user-assigned identities to attach (the system-assigned identity is always enabled). | `list(string)` | `[]` | no |
| vnet\_integration\_enabled | Set to true when integration\_subnet\_id comes from a subnet created in the same apply. Null means: enabled when the ID is set. | `bool` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| always\_on | Whether Always On is enabled on the Function App. |
| application\_insights\_connection\_string | n/a |
| default\_hostname | n/a |
| function\_app\_id | n/a |
| function\_app\_name | n/a |
| inbound\_access | How the app and its SCM (Kudu) site accept public traffic: public\_network\_access\_enabled, default\_action, scm\_uses\_main\_rules and scm\_default\_action. |
| key\_vault\_id | ID of the Key Vault the app uses (dedicated or existing), or null. |
| key\_vault\_uri | n/a |
| principal\_id | Principal ID of the Function App's system-assigned identity. |
| private\_endpoint\_ip\_addresses | Endpoint key (sites, blob, queue, table, key\_vault) => private IP address. |
| resource\_group\_name | n/a |
| security | Security settings as deployed, for tests and reviews: the dedicated Key Vault (null without one), Shared Key on the app's storage, and the roles of every declared connection. |
| service\_bus\_sender\_role\_assignment\_ids | Azure Service Bus Data Sender role assignment IDs, by topic name. |
| service\_bus\_subscription\_ids | n/a |
| service\_plan\_id | n/a |
| storage\_account\_id | n/a |
| storage\_account\_name | n/a |
| storage\_shared\_access\_key\_enabled | Whether Shared Key (account key and SAS) authorization is enabled on the app's storage account. |
| storage\_uses\_managed\_identity | Whether the Functions host reaches its storage with the managed identity instead of an access key. |
<!-- END_TF_DOCS -->
