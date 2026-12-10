# Networking: lock the integration platform to a virtual network

By default the example platform runs on public endpoints, secured by Entra ID and managed identities. Many
organisations also want the traffic between Function Apps, Service Bus, Key Vault and storage to stay inside
their own network. This page explains the two common ways to do that, how the modules implement them, and
what each one costs you.

Modules: [integration_network](../terraform/modules/composite/networking/integration_network) (composite) and the basic
modules in [terraform/modules/basic/network](../terraform/modules/basic/network): `virtual_network`, `subnet`,
`network_security_group`, `route_table`, `virtual_network_peering`, `private_dns_zone`, `private_endpoint`.

## The building blocks

| Piece | What it does | Module |
| ----- | ------------ | ------ |
| Spoke virtual network | The address space of the integration platform, usually peered with a central hub | `virtual_network`, `virtual_network_peering` |
| App subnet | Function Apps and Web Apps join it through **regional VNet integration** (delegation `Microsoft.Web/serverFarms`), so their outbound traffic starts in your network | `subnet`, `function_app_stack.integration_subnet_id` |
| NSG per subnet | Allow and deny rules per subnet, with flow logs to Log Analytics | `network_security_group` |
| Route table | Optional: `0.0.0.0/0` to the hub firewall, so outbound traffic is inspected (forced tunnelling) | `route_table` |
| Service endpoints | Option A: the subnet reaches a service over the Azure backbone with its private source address, and the service firewall allows that subnet | `subnet.service_endpoints` + service firewalls |
| Private endpoints | Option B: the service gets a private IP in a dedicated subnet, and public access can be turned off | `private_endpoint` |
| Private DNS zones | Option B: `privatelink.*` zones that resolve the service names to the private IPs | `private_dns_zone` |

![Option A: VNet integration and service endpoints](diagrams/integration-network-service-endpoints.png)

![Option B: VNet integration, private endpoints and private DNS](diagrams/integration-network-private-endpoints.png)

## Option A or option B?

| | A: service endpoints | B: private endpoints |
| - | -------------------- | -------------------- |
| Service keeps a public endpoint | Yes, its firewall only lets your subnet (and chosen IPs) in | No, public access can be off |
| Reachable from on-premises or a peered network | No, only from the subnet with the endpoint | Yes, through peering, VPN or ExpressRoute |
| DNS changes | None | `privatelink.*` zones linked to every VNet that resolves the names (and conditional forwarders on-premises) |
| Extra cost | None for the endpoints | Per endpoint per hour plus per GB processed, see [Private Link pricing](https://azure.microsoft.com/pricing/details/private-link/) |
| Service Bus tier | Premium (VNet rules) | Premium (private endpoints) |
| Exfiltration protection | Weak: the subnet may reach *any* instance of the service unless you add service endpoint policies | Strong: the endpoint maps to one resource |

Microsoft's comparison: [Compare private endpoints and service endpoints](https://learn.microsoft.com/azure/virtual-network/vnet-integration-for-azure-services#compare-private-endpoints-and-service-endpoints).

A common path is to start with option A for development environments and use option B for production, or
to use B everywhere once the hub provides DNS.

## Try both in the example

The example has a `network_mode` variable: `public` (default), `service_endpoints` or `private_endpoints`.
Both modes plan in the mocked test, without an Azure account:

```bash
cd terraform/examples/integration_platform
terraform init -backend=false
terraform test                                   # plans public, service_endpoints and private_endpoints
terraform plan -var network_mode=private_endpoints -var subscription_id=<your subscription>   # against Azure
```

Or deploy it with the pipeline: run **deploy-example** (Actions tab, *Run workflow*) and pick `network_mode`.
The reusable `terraform-deploy.yml` passes it to Terraform through its `tf_vars` input. Switching an existing
deployment from `service_endpoints` to `private_endpoints` is an in-place change: the plan adds the endpoint
subnet, zones and endpoints, and removes the firewall rules.

What changes per mode:

| Resource | `service_endpoints` | `private_endpoints` |
| -------- | ------------------- | ------------------- |
| Virtual network | `vnet-shared-<env>-<region>`, `/22` from `network_address_space` | same |
| Subnets | `snet-app` (`/26`, delegated, service endpoints ServiceBus, Storage, KeyVault) | `snet-app` (`/26`, delegated) and `snet-private-endpoints` (`/26`) |
| Service Bus | Premium, firewall: default Deny, allow `snet-app` | Premium, private endpoint `namespace`, public access off |
| Shared Key Vault | Firewall: default Deny, allow `snet-app` | Private endpoint `vault`, public access off |
| App storage | Firewall: default Deny, allow `snet-app`; host connects with its managed identity, Shared Key off | Firewall: default Deny, private endpoints `blob`, `queue`, `table`; managed identity, Shared Key off |
| Function Apps | VNet integration on `snet-app`, all outbound traffic routed through it | Same, plus a private endpoint `sites`; app and SCM (Kudu) site deny all public traffic |
| Private DNS zones | none | `key_vault`, `service_bus`, `blob`, `queue`, `table`, `sites` |
| NSG on `snet-private-endpoints` | none (no subnet) | Inbound only from `snet-app` on 443 and 5671-5672, the rest of the VNet denied |

## Rules that make it work

- **One App Service plan per integration subnet.** Apps on the same plan share the subnet. Use a `/26` or larger:
  every instance of the plan takes an address, and a scale-out or a slot swap needs room for both. See
  [Integrate your app with an Azure virtual network](https://learn.microsoft.com/azure/app-service/overview-vnet-integration#subnet-requirements).
- **Route all outbound traffic** through the VNet (`vnet_route_all_enabled`, set by `function_app_stack` when the
  subnet is set), otherwise calls to public endpoints skip your network and your firewall rules.
- **Service endpoints are per subnet, not per resource.** Turn them on in the subnet *and* allow the subnet in the
  service firewall; with only one of the two, the service rejects the traffic.
- **Service Bus needs Premium** for virtual network rules and private endpoints
  ([Service Bus network security](https://learn.microsoft.com/azure/service-bus-messaging/network-security)).
  Premium is billed per messaging unit and hour: turn test environments off when you are done.
- **A private endpoint needs its DNS record.** The module adds a DNS zone group, so Azure writes the A record into
  the matching `privatelink.*` zone. Every VNet that must resolve the name, including a hub with a DNS resolver
  for on-premises clients, needs a link to the zone (`private_dns_zone_virtual_network_links`). Zone names:
  [Private endpoint DNS zone values](https://learn.microsoft.com/azure/private-link/private-endpoint-dns).
- **Keep `private_endpoint_network_policies = Enabled`** on the private endpoint subnet if the NSG should also
  filter traffic to the endpoints
  ([Manage network policies for private endpoints](https://learn.microsoft.com/azure/private-link/disable-private-endpoint-network-policy)).
  The example admits only the app subnet (HTTPS and AMQP) and denies the rest of the VNet; add the hub or
  on-premises ranges to `security_rules` when clients there must reach the endpoints.
- **A private endpoint does not close the public one.** Microsoft: *"Private endpoints and public access can
  coexist on an app"*, and access restrictions *"aren't evaluated for traffic through the private endpoint"*
  ([private endpoints for apps](https://learn.microsoft.com/azure/app-service/networking/private-endpoint)). With
  `private_endpoints` the example sets `ip_restriction_default_action = "Deny"` without rules, so public traffic is
  refused and the private endpoint still works, and gives the SCM (Kudu) site its own deny-all rules
  (`scm_use_main_ip_restriction = false`). Clients such as the load test must then run inside the network. Once the
  pipeline agent runs inside the network too, set `public_network_access_enabled = false` instead.
- **The deployer must still reach the data plane it writes to.** Terraform writes Key Vault secrets through the
  Key Vault data plane, so a vault that only accepts the private endpoint also needs the pipeline agent inside the
  network (a self-hosted runner or a [Managed DevOps Pool](https://learn.microsoft.com/azure/devops/managed-devops-pools/overview)).
  The example keeps the subscriber's own vault (where Terraform writes a secret) reachable for that reason, and
  sets `features { storage { data_plane_available = false } }` so refreshing a locked storage account stays on
  Azure Resource Manager.
- **Create storage tables through Azure Resource Manager.** A storage firewall that admits only the app subnet
  answers 403 to a hosted runner when `azurerm_storage_table` checks for the table. `function_app_stack` creates
  its tables with `azapi_resource` (`Microsoft.Storage/storageAccounts/tableServices/tables`), which stays on
  Azure Resource Manager, so the pipeline still owns the tables and the firewall stays closed.
- **Hosted runners get a temporary firewall opening.** With `open_data_plane_firewalls` (GitHub, on in
  `deploy-example` for the networked modes) or `OpenDataPlaneFirewalls` (Azure DevOps), the deploy job adds the
  runner's public IP to every storage account and Key Vault in the root module's `deployer_firewalls` output
  right before `terraform apply`, and removes it in a cleanup step that also runs when apply fails
  ([`pipelines/scripts/deployer-firewall.sh`](../pipelines/scripts/deployer-firewall.sh)). For the code deploy it
  also allows the IP on the SCM sites in `deployer_scm_sites`, after apply (an apply that changes an app's site
  config resets its SCM rules), and removes that rule too. The plan runs with
  the firewalls closed, so the IP never appears as drift. Limits: it opens only firewalls that already exist
  in the state (a firewall created in the same run stays closed, which is why tables go through Azure Resource
  Manager), and it can't help a service whose public network access is off (private endpoints only).
- **Production path: run the pipeline agent inside the network.** Hosted GitHub runners and Microsoft-hosted
  Azure DevOps agents reach Azure over the internet, so they only work while every data plane they touch stays
  reachable or is created through Azure Resource Manager. Plan network access for the deployer up front: for
  production use a VNet-integrated agent pool, either a self-hosted runner/agent in a subnet or
  [Managed DevOps Pools](https://learn.microsoft.com/azure/devops/managed-devops-pools/configure-networking)
  injected into your VNet, and keep public access off. Opening the firewall to runner IPs trades security for
  convenience and is not used here.
- **Keep Always On for apps on a Dedicated plan.** An idle host on a Basic, Standard or Premium v3 plan does not
  wake up for Service Bus messages. `function_app_stack` turns `always_on` on by default for Dedicated plans and
  off for Consumption and Elastic Premium
  ([Always On](https://learn.microsoft.com/azure/azure-functions/dedicated-plan#always-on)).
- **Peering is two resources.** Spoke to hub lives with the spoke; hub to spoke needs write access to the hub
  (`hub.create_reverse_peering` in the same subscription, or the hub owner adds it).

## Further reading

- [Hub-spoke network topology in Azure](https://learn.microsoft.com/azure/architecture/networking/architecture/hub-spoke)
- [Azure Functions networking options](https://learn.microsoft.com/azure/azure-functions/functions-networking-options)
- [Virtual network service endpoints](https://learn.microsoft.com/azure/virtual-network/virtual-network-service-endpoints-overview)
- [What is a private endpoint?](https://learn.microsoft.com/azure/private-link/private-endpoint-overview)
- [Azure Private Endpoint DNS integration](https://learn.microsoft.com/azure/private-link/private-endpoint-dns-integration)
- [Network security groups](https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview)
