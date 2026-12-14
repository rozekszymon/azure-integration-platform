// Runs a full plan against a mocked azurerm provider: no Azure credentials needed.
// It proves that all count/for_each expressions are known at plan time when the
// layers are wired together in one apply.
mock_provider "azapi" {}

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
    }
  }

  mock_data "azurerm_monitor_diagnostic_categories" {
    defaults = {
      log_category_types = ["AuditEvent"]
      metrics            = ["AllMetrics"]
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
}

run "reject_unprotected_production_vaults" {
  command = plan
  variables {
    environment                        = "prd"
    key_vault_purge_protection_enabled = false
  }
  expect_failures = [var.key_vault_purge_protection_enabled]
}

run "plan_dev" {
  command = plan

  assert {
    condition     = module.subscriber_names.application.key_vault == "kvorderssubscriberdevweu"
    error_message = "Key Vault names must be compact and at most 24 characters."
  }

  assert {
    condition = (
      module.workload.resource_group_id == null &&
      module.workload.resource_group_name == "rg-orders-dev-weu" &&
      module.landing_zone.resource_group_name == "rg-shared-dev-weu" &&
      module.publisher.resource_group_name == "rg-orders-publisher-dev-weu" &&
      module.subscriber.resource_group_name == "rg-orders-subscriber-dev-weu"
    )
    error_message = "By default the deployment must not create resource groups: the vending pipeline creates them with the same names."
  }

  assert {
    condition     = module.workload.sku_name == "B2"
    error_message = "dev should use the non-production plan SKU."
  }

  assert {
    condition     = module.publisher.always_on && module.subscriber.always_on
    error_message = "Apps on a Dedicated plan need Always On, or the Service Bus trigger never wakes an idle host."
  }

  assert {
    condition     = length(module.subscriber.service_bus_subscription_ids) == 1
    error_message = "The subscriber should own one subscription."
  }
  assert {
    condition     = keys(module.publisher.service_bus_sender_role_assignment_ids) == ["orders"]
    error_message = "The publisher must get Azure Service Bus Data Sender on the orders topic."
  }

  assert {
    condition = alltrue([
      module.publisher.storage_uses_managed_identity, module.subscriber.storage_uses_managed_identity,
      !module.publisher.storage_shared_access_key_enabled, !module.subscriber.storage_shared_access_key_enabled,
    ])
    error_message = "On a Dedicated plan the Functions host must reach its storage with its managed identity, with Shared Key off."
  }

  assert {
    condition     = module.publisher.inbound_access.default_action == "Allow" && module.publisher.inbound_access.scm_uses_main_rules && length(output.deployer_scm_sites) == 0
    error_message = "In public mode the apps stay reachable and the SCM site follows the app's rules."
  }
  // Security first: no keys, no open vaults, no data role for the deployer, no namespace-wide roles.

  assert {
    condition     = !module.landing_zone.security.service_bus.local_auth_enabled
    error_message = "Service Bus local (SAS) auth must be off: the apps connect with their managed identity."
  }

  assert {
    condition = alltrue([for vault in [module.landing_zone.security.key_vault, module.subscriber.security.key_vault] : (
      vault.rbac_authorization_enabled && vault.default_action == "Deny" && !vault.template_deployment_enabled && !vault.deployer_is_secrets_officer
    )])
    error_message = "Both Key Vaults use RBAC, deny by default, refuse ARM template reads and give the deployer no data role (Terraform writes no secrets)."
  }

  assert {
    condition     = module.landing_zone.workload_identity == null
    error_message = "No shared workload identity: each app has its own identity with exact roles."
  }

  assert {
    condition     = keys(module.subscriber.service_bus_subscription_ids) == ["orders-subscriber"] && length(module.subscriber.security.connection_roles) == 0
    error_message = "The subscriber gets Data Receiver on its own subscription only, nothing namespace-wide."
  }

  assert {
    condition     = module.landing_zone.security.key_vault.purge_protection_enabled && module.landing_zone.security.key_vault.soft_delete_retention_days == 90
    error_message = "Without dev.tfvars (acc, prd) the vaults keep purge protection and 90 days of retention."
  }
}

run "plan_prd" {
  command = plan

  variables {
    environment               = "prd"
    production_zone_redundant = true
  }

  assert {
    condition     = module.workload.sku_name == "P1v3"
    error_message = "prd should use the production plan SKU."
  }

  assert {
    condition     = module.workload.zone_balancing_enabled
    error_message = "prd.tfvars spreads the production plan over availability zones."
  }

  assert {
    condition     = !module.workload.delete_lock_enabled
    error_message = "The pipeline identity cannot create locks (no Microsoft.Authorization/locks/*): prd must plan without a Terraform lock; the owner locks with scripts/setup/lock-resource-groups."
  }
}

// The two ways of locking the platform to a virtual network. Both must plan in one apply,
// with the network, the shared layer and the apps wired together.

run "plan_service_endpoints" {
  command = plan

  variables {
    network_mode = "service_endpoints"
  }

  assert {
    condition     = length(module.network) == 1 && keys(module.network[0].subnet_ids) == ["app"]
    error_message = "service_endpoints needs only the app (VNet integration) subnet."
  }

  assert {
    condition     = length(module.network[0].private_dns_zone_ids) == 0
    error_message = "service_endpoints needs no private DNS zones."
  }

  assert {
    condition     = length(module.landing_zone.private_endpoint_ip_addresses) == 0 && length(module.publisher.private_endpoint_ip_addresses) == 0
    error_message = "service_endpoints must not create private endpoints."
  }

  assert {
    condition = alltrue([for vault in [module.landing_zone.security.key_vault, module.subscriber.security.key_vault] : (
      vault.default_action == "Deny"
    )]) && length(output.deployer_firewalls) == 2
    error_message = "Both vaults admit only the app subnet, and the pipeline opens only the two storage accounts it writes to."
  }

  assert {
    condition     = module.landing_zone.names.service_bus == "sbns-shared-dev-weu-01"
    error_message = "Shared names must not change with the network mode."
  }
}

run "plan_private_endpoints" {
  command = plan

  variables {
    network_mode = "private_endpoints"
  }

  assert {
    condition     = toset(keys(module.network[0].subnet_ids)) == toset(["app", "private-endpoints"])
    error_message = "private_endpoints needs an app subnet and a private endpoint subnet."
  }

  assert {
    condition     = toset(keys(module.network[0].private_dns_zone_ids)) == toset(["blob", "key_vault", "queue", "service_bus", "sites", "table"])
    error_message = "Every service with a private endpoint needs its private DNS zone."
  }

  assert {
    condition     = toset(keys(module.landing_zone.private_endpoint_ip_addresses)) == toset(["namespace", "vault"])
    error_message = "The shared Key Vault and Service Bus need private endpoints."
  }

  assert {
    condition     = toset(keys(module.publisher.private_endpoint_ip_addresses)) == toset(["blob", "queue", "sites", "table"])
    error_message = "The publisher needs endpoints for the app and its storage."
  }

  assert {
    condition     = toset(keys(module.subscriber.private_endpoint_ip_addresses)) == toset(["blob", "key_vault", "queue", "sites", "table"])
    error_message = "The subscriber also needs an endpoint for its dedicated Key Vault."
  }

  assert {
    condition = alltrue([for vault in [module.landing_zone.security.key_vault, module.subscriber.security.key_vault] : (
      !vault.public_network_access_enabled
    )]) && !module.landing_zone.security.service_bus.public_network_access_enabled
    error_message = "With private endpoints the vaults and Service Bus have no public endpoint at all."
  }

  assert {
    condition = alltrue([for app in [module.publisher, module.subscriber] : (
      app.inbound_access.default_action == "Deny" && !app.inbound_access.scm_uses_main_rules && app.inbound_access.scm_default_action == "Deny"
    )])
    error_message = "With private endpoints the apps and their SCM sites must deny all public traffic."
  }

  assert {
    condition     = length(output.deployer_scm_sites) == 2
    error_message = "Both SCM sites must be listed, so the pipeline can allow its agent for the code deploy."
  }

  assert {
    condition     = keys(module.network[0].network_security_group_ids) == ["app", "private-endpoints"] && keys(local.subnets["private-endpoints"].security_rules) == ["allow-app-to-private-endpoints", "deny-other-vnet-inbound"]
    error_message = "The private endpoint subnet needs its NSG, which admits only the app subnet."
  }
}
