variable "location" {
  type        = string
  description = "Azure region."
}

variable "resource_group_name" {
  type        = string
  description = "Resource group of the application. Created when create_resource_group is true."
}

variable "create_resource_group" {
  type        = bool
  description = "Create resource_group_name (one resource group per application)."
  default     = false
}

variable "function_app_name" {
  type        = string
  description = "Name of the Function App (globally unique)."
}

variable "storage_account_name" {
  type        = string
  description = "Name of the backend storage account (3-24 lowercase letters and digits, globally unique)."
}

variable "storage_replication_type" {
  type        = string
  description = "Replication of the backend storage account."
  default     = "LRS"
}

variable "storage_uses_managed_identity" {
  type        = bool
  description = "Connect to the backend storage (AzureWebJobsStorage) with the system-assigned identity instead of an access key. Adds Storage Blob Data Owner, Storage Queue Data Contributor and Storage Table Data Contributor on the account. Set to false to keep the old access key connection."
  default     = true
}

variable "storage_shared_access_key_enabled" {
  type        = bool
  description = "Keep Shared Key access on the storage account when storage_uses_managed_identity is true. Null turns it off for Dedicated plans and keeps it for Consumption (Y1) and Elastic Premium (EP*), whose Azure Files content share has no managed identity support. Root modules that refresh the storage data plane need storage_use_azuread = true in the azurerm provider, or features { storage { data_plane_available = false } }."
  default     = null
}

variable "service_plan_name" {
  type        = string
  description = "Create a service plan with this name. Leave null and set existing_service_plan_id to reuse a plan."
  default     = null
}

variable "service_plan_sku" {
  type        = string
  description = "SKU of the plan created with service_plan_name, e.g. EP1 (Elastic Premium) or B1/P0v3 (Dedicated). Y1 (Linux Consumption) still works, but Microsoft retires it on 30 September 2028."
  default     = null

  validation {
    condition     = var.service_plan_name == null || var.service_plan_sku != null
    error_message = "Set service_plan_sku together with service_plan_name. There is no default any more: Linux Consumption (Y1) retires on 30 September 2028."
  }
}

variable "existing_service_plan_id" {
  type        = string
  description = "ID of an existing plan (e.g. workload_base output). Used when service_plan_name is null."
  default     = null
}

variable "application_stack" {
  type = object({
    dotnet_version              = optional(string)
    use_dotnet_isolated_runtime = optional(bool)
    python_version              = optional(string)
    node_version                = optional(string)
    java_version                = optional(string)
    powershell_core_version     = optional(string)
  })
  description = "Runtime stack of the Function App."
  default = {
    dotnet_version              = "10.0"
    use_dotnet_isolated_runtime = true
  }
}

variable "application_insights_connection_string" {
  type        = string
  description = "Application Insights connection string (e.g. from the monitoring composite)."
  default     = null
  sensitive   = true
}

variable "app_settings" {
  type        = map(string)
  description = "Extra app settings. They override the settings this module adds."
  default     = {}
}

variable "always_on" {
  type        = bool
  description = "Keep the app loaded. Null turns it on for Dedicated plans (B, S, P SKUs) and off for Consumption (Y1) and Elastic Premium (EP*), which scale on their own. On a Dedicated plan without Always On the host goes idle and non-HTTP triggers such as Service Bus do not wake it."
  default     = null
}

variable "existing_service_plan_sku" {
  type        = string
  description = "SKU of existing_service_plan_id (e.g. workload_base sku_name), used to pick the always_on default. Null assumes a Dedicated plan."
  default     = null
}

variable "user_assigned_identity_ids" {
  type        = list(string)
  description = "Extra user-assigned identities to attach (the system-assigned identity is always enabled)."
  default     = []
}

variable "integration_subnet_id" {
  type        = string
  description = "Subnet for regional VNet integration. Also routes all outbound traffic through the VNet."
  default     = null
}

variable "ip_restrictions" {
  type = list(object({
    ip_address                = optional(string),
    service_tag               = optional(string),
    virtual_network_subnet_id = optional(string),
    name                      = optional(string),
    priority                  = optional(number),
    action                    = optional(string),
    headers = optional(list(object({
      x_azure_fdid      = optional(list(string)),
      x_fd_health_probe = optional(list(string)),
      x_forwarded_for   = optional(list(string)),
      x_forwarded_host  = optional(list(string))
    })))
  }))
  description = "Inbound access restrictions."
  default     = []
}

variable "ip_restriction_default_action" {
  type        = string
  description = "Action for public traffic that matches no ip_restrictions rule: Allow or Deny. Null means Deny when ip_restrictions is set, else Allow. Private endpoint traffic is not subject to access restrictions, so Deny without rules makes the app reachable only through its private endpoint."
  default     = null
}

variable "scm_use_main_ip_restriction" {
  type        = bool
  description = "Apply the app's access restrictions to the SCM (Kudu) site too. Set to false to give the SCM site its own rules (scm_ip_restrictions, scm_ip_restriction_default_action)."
  default     = true
}

variable "scm_ip_restrictions" {
  type = list(object({
    ip_address                = optional(string),
    service_tag               = optional(string),
    virtual_network_subnet_id = optional(string),
    name                      = optional(string),
    priority                  = optional(number),
    action                    = optional(string),
    headers = optional(list(object({
      x_azure_fdid      = optional(list(string)),
      x_fd_health_probe = optional(list(string)),
      x_forwarded_for   = optional(list(string)),
      x_forwarded_host  = optional(list(string))
    })))
  }))
  description = "Access restrictions of the SCM (Kudu) site, used when scm_use_main_ip_restriction is false."
  default     = []
}

variable "scm_ip_restriction_default_action" {
  type        = string
  description = "Action for SCM traffic that matches no scm_ip_restrictions rule: Allow or Deny. Null uses the app's default action."
  default     = null
}

variable "log_analytics_workspace_id" {
  type        = string
  description = "Send Function App diagnostics to this workspace. Null disables diagnostics."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags for all resources."
  default     = {}
}

variable "diagnostics_enabled" {
  type        = bool
  description = "Set to true when log_analytics_workspace_id comes from a resource created in the same apply. Null means: enabled when the ID is set."
  default     = null
}

variable "storage_diagnostic_logs_enabled" {
  type        = bool
  description = "Also send the blob, queue and table resource logs of the app's storage to the workspace. Metrics are always sent with diagnostics; the logs are off by default because the Functions host polls its storage all the time, which makes them large."
  default     = false
}

variable "vnet_integration_enabled" {
  type        = bool
  description = "Set to true when integration_subnet_id comes from a subnet created in the same apply. Null means: enabled when the ID is set."
  default     = null
}

variable "storage_tables" {
  type        = list(string)
  description = "Tables to create in the app's storage account. Adds the TableStorage__ServiceUri app setting."
  default     = []
}

variable "extra_storage_roles" {
  type        = list(string)
  description = "Extra roles for the app on its storage account, e.g. [\"Storage Table Data Contributor\"]."
  default     = []
}

variable "application_insights_name" {
  type        = string
  description = "Create a dedicated Application Insights with this name on log_analytics_workspace_id. Null uses application_insights_connection_string instead."
  default     = null
}

variable "key_vault" {
  type = object({
    id  = string
    uri = string
  })
  description = "Existing RBAC Key Vault the app reads. Grants \"Key Vault Secrets User\" and sets KeyVaultUri. Use this or dedicated_key_vault."
  default     = null
}

variable "dedicated_key_vault" {
  type = object({
    name                          = string
    purge_protection_enabled      = optional(bool, true)
    soft_delete_retention_days    = optional(number, 90)
    secret_officers               = optional(list(string), []) // e.g. the dev team group, gets "Key Vault Secrets Officer"
    public_network_access_enabled = optional(bool, true)
    network_acls = optional(object({
      bypass                     = optional(string, "AzureServices")
      default_action             = optional(string, "Deny")
      ip_rules                   = optional(list(string), [])
      virtual_network_subnet_ids = optional(list(string), [])
    }))
  })
  description = "Create a Key Vault (RBAC) for this app only. The app gets Secrets User and secret_officers (groups) get Secrets Officer; the deployer gets Secrets Officer only when key_vault_secret_names is not empty. network_acls null denies everything except trusted Azure services."
  default     = null
}

variable "key_vault_secret_names" {
  type        = list(string)
  description = "Names of the secrets Terraform writes into the app's Key Vault, e.g. [\"ExternalApi--ClientSecret\"] (.NET style Section--Key). Prefer no secrets at all: a connection with a managed identity needs none. The values come from key_vault_secret_values."
  default     = []
}

variable "key_vault_secret_values" {
  type        = map(string)
  description = "Secret values by name, for key_vault_secret_names. Ephemeral and written with value_wo: the values never reach the plan file or the state. Pass them again at apply time (TF_VAR_...)."
  default     = {}
  sensitive   = true
  ephemeral   = true
}

variable "key_vault_secrets_version" {
  type        = number
  description = "Raise by one to write new values of key_vault_secret_values (rotation). Write-only values are only sent when this changes."
  default     = 1
}

variable "connections" {
  type = map(object({
    to          = string // resource ID of the target, the narrowest one that works
    kind        = string // e.g. servicebus_queue, storage_container, eventgrid_topic (role catalogue, connections)
    can         = string // e.g. send, receive, read_write, publish
    description = optional(string)
  }))
  description = "Other resources this app talks to with its own identity. The exact data roles come from the role catalogue (basic/connections). Its own storage, Key Vault, topics and subscriptions are wired already."
  default     = {}
  validation {
    condition = alltrue([
      for connection in values(var.connections) :
      can(jsondecode(file("${path.module}/../../basic/role_catalogue/roles.json")).connections[connection.kind][connection.can])
    ])
    error_message = "Unknown kind or action. Use a kind and a can from the role catalogue (terraform/modules/basic/role_catalogue/roles.json, connections), or add one there first."
  }
}

variable "service_bus" {
  type = object({
    namespace_id              = string
    fully_qualified_namespace = string                     // <name>.servicebus.windows.net
    sender_topics             = optional(list(string), []) // names of topics the app publishes to: Data Sender on each topic
    sender_topic_ids          = optional(map(string), {})  // same, as name => topic ID, for topics created in the same apply
    subscriptions = optional(map(object({
      topic_name                                = optional(string) // topic that already exists in the namespace
      topic_id                                  = optional(string) // or the topic ID, for a topic created in the same apply
      sql_filter_query                          = optional(string)
      requires_session                          = optional(bool, false)
      max_delivery_count                        = optional(number, 10)
      lock_duration                             = optional(string, "PT1M")
      dead_lettering_on_message_expiration      = optional(bool, true)
      dead_lettering_on_filter_evaluation_error = optional(bool, true)
      batched_operations_enabled                = optional(bool, true)
    })), {}) // subscriptions the app owns on existing topics: Data Receiver on each subscription
  })
  description = "Shared Service Bus the app uses with its managed identity. Creates the app's own topic subscriptions and least-privilege role assignments, and sets ServiceBusConnection__fullyQualifiedNamespace. Null skips it."
  default     = null
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow inbound public access to the Function App. With false, only the private endpoint (and the SCM site through it) is reachable, so deployments need a self-hosted agent in the network."
  default     = true
}

variable "storage_public_network_access" {
  type        = string
  description = "Public network access of the app's storage account: Enabled or Disabled. Keep Enabled with storage_network_rules for the service endpoint setup."
  default     = "Enabled"
}

variable "storage_network_rules" {
  type = object({
    default_action             = optional(string, "Deny")
    bypass                     = optional(list(string), ["AzureServices"])
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), []) // e.g. the integration subnet with the Microsoft.Storage service endpoint
  })
  description = "Storage firewall. Lock the storage to the integration subnet (service endpoints) or deny all and use private_endpoint. Null leaves it open."
  default     = null
}

variable "private_endpoint" {
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(map(string), {}) // service key => zone ID: sites, blob, queue, table, key_vault (integration_network output)
    function_app         = optional(bool, true)      // inbound to the app (sites)
    storage              = optional(list(string), ["blob", "queue", "table"])
    key_vault            = optional(bool, true) // only for dedicated_key_vault
  })
  description = "Private endpoints for the app (sites), its storage sub-resources and its dedicated Key Vault in subnet_id, with DNS records in the matching zones. Outbound traffic still needs integration_subnet_id. Null creates none."
  default     = null
}
