<p align="center">
  <img src="docs/images/banner.jpg" alt="Azure integration platform: Terraform modules in layers, 10,000 orders load tested" width="100%">
</p>

<h1 align="center">Azure integration platform</h1>

<p align="center">
  <a href="https://github.com/rozekszymon/azure-integration-platform/actions/workflows/terraform.yml"><img src="https://github.com/rozekszymon/azure-integration-platform/actions/workflows/terraform.yml/badge.svg" alt="terraform"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-674AFC.svg" alt="License: MIT"></a>
  <a href="https://registry.terraform.io/providers/hashicorp/azurerm/latest"><img src="https://img.shields.io/badge/azurerm-5.x-844FBA.svg?logo=terraform&logoColor=white" alt="azurerm 5.x"></a>
  <img src="https://img.shields.io/badge/Azure-Service%20Bus%20%C2%B7%20Functions-0078D4.svg?logo=microsoftazure&logoColor=white" alt="Azure">
  <img src="https://img.shields.io/badge/.NET%2010-isolated%20Functions-512BD4.svg?logo=dotnet&logoColor=white" alt=".NET 10">
  <a href="skills"><img src="https://img.shields.io/badge/Claude%20Code-skills-D97757.svg" alt="Claude Code skills"></a>
  <a href="https://www.linkedin.com/in/szymon-rozek-2455b4156/"><img src="https://img.shields.io/badge/LinkedIn-Szymon%20Ro%C5%BCek-0A66C2.svg?logo=linkedin&logoColor=white" alt="LinkedIn"></a>
  <a href="https://x.com/szymon_rozek"><img src="https://img.shields.io/badge/X-@szymon__rozek-000000.svg?logo=x&logoColor=white" alt="X"></a>
  <a href="https://github.com/rozekszymon/azure-integration-platform/stargazers"><img src="https://img.shields.io/github/stars/rozekszymon/azure-integration-platform?style=flat&color=674AFC" alt="GitHub stars"></a>
</p>

**An Azure integration platform (Service Bus, Function Apps, Key Vault, API Management, Logic Apps) as layered
Terraform modules, with secretless pipelines, that you can plan and test in under a minute without an Azure
account, and that was deployed and load tested with 10,000 orders on a real subscription.**

![Integration platform: shared, workload and application layers](docs/diagrams/integration-platform.png)

## Try it in 3 commands

No Azure credentials needed: the example test plans the whole platform against a mocked `azurerm` provider.

```bash
git clone https://github.com/rozekszymon/azure-integration-platform
cd azure-integration-platform/terraform/examples/integration_platform
terraform init -backend=false && terraform test
```

![terraform test: 2 passed, 0 failed](docs/images/terraform-test.gif)

The output above is the real output of the example test in the [terraform workflow](.github/workflows/terraform.yml)
(Terraform 1.17, azurerm 5.16; the module list from `init` is shortened).

## What you get

- 39 Terraform modules in three layers: shared (`integration_landing_zone`), workload (`workload_base`) and
  application (`function_app_stack`), built from 33 basic modules with one Azure resource each.
- Private networking when you need it: one switch puts the platform in a VNet, with service endpoints or
  private endpoints and private DNS, tested live on Azure ([how to choose](docs/networking.md)).
- Security first: managed identities by default, entity-scoped Service Bus roles, OAuth 2.0
  app roles for APIs, and pipelines that sign in with OIDC
  ([how](#security-first), tested live on 2026-12-14).
- Tested before it touches Azure: `terraform test` with mocked providers in CI on every pull request.
- Run on real Azure: sample .NET 10 publisher and subscriber function apps and a Service Bus load test, with
  every live run listed in [docs/testing](docs/testing/live-tests.md); the [lessons](docs/lessons/README.md) are written
  as rules with the numbers behind them, and [docs/standards](docs/standards/microsoft.md) maps the repository to
  Microsoft's guidance.
- Claude Code skills that teach an AI agent these conventions: `npx skills add rozekszymon/azure-integration-platform`.
  For C#, Functions messaging, APIs and tests, see [claude-skills](https://github.com/rozekszymon/claude-skills).

The story behind it is a five-part series on [dev.to](https://dev.to/szymon_roek_04933f670404/azure-terraform-modules-in-layers-tested-before-they-touch-azure-31gi).

- New here? Start with the [setup guide](docs/setup/README.md) and the [example](terraform/examples/integration_platform).
- Lessons from the live runs, written as rules: [docs/lessons](docs/lessons/README.md).
- Releases: [CHANGELOG.md](CHANGELOG.md). License: [MIT](LICENSE). Contributing: [CONTRIBUTING.md](CONTRIBUTING.md).

If this saves you time, a star helps other people find it.

## Repository layout

```text
terraform/
  modules/
    basic/       focused resources and utilities, including naming and the shared role catalogue
    composite/   combined modules built from basic modules: a whole layer or stack in one call
      networking/  network composites: VNet, subnets, NSGs, routes, private DNS and peering in one call
  examples/      complete root modules that combine composites, with plan tests
  platform/      platform roots run by the platform team: resource group vending
platform/        projects.yaml: which projects and environments get resource groups, owners, developer groups
bicep/           Bicep modules (naming today, more coming), same basic/composite split
pipelines/       deployment pipelines: GitHub Actions and Azure DevOps (plan -> approval -> apply), resource group vending
src/             sample .NET 10 publisher and subscriber Function Apps
tools/           load test for the message flow
scripts/         validate.sh, docs.sh, security-scan.sh, setup/ (one-time identity and role setup), diagrams/
skills/          Claude Code skills for these conventions
docs/            index in docs/README.md: security/, setup/, testing/ (live tests + security evidence), lessons/, standards/, diagrams/
```

Start with a **composite** module when you want a working stack quickly; use **basic** modules when you
need full control over a single resource.

### What teams can reuse

Inventory on 2026-12-14. Counts include tracked files only. The design references describe the rationale for the split.

| Layer | What is reusable | Limits and evidence | Design reference |
| --- | --- | --- | --- |
| [Terraform modules](terraform/modules) | 35 basic modules and 6 composites, each with a README and input or output documentation | 12 of 41 have their own Terraform tests. The [Function stack](terraform/modules/composite/function_app_stack/variables.tf) has 42 inputs, including optional settings. Start with one use case. | [Azure Verified Modules classifications](https://azure.github.io/Azure-Verified-Modules/specs/module-specs/) |
| [Platform](terraform/platform/resource_groups) and [example](terraform/examples/integration_platform) | Keep resource group provisioning separate from application deployments | [Project inventory](platform/projects.yaml) supplies project data. The only complete workload example is Orders. | [Microsoft IaC guidance](https://learn.microsoft.com/en-us/azure/well-architected/operational-excellence/infrastructure-as-code-design) |
| [Bicep](bicep/modules/basic/naming) | Shared naming conventions | Only naming has a Bicep implementation. [Parity checks](scripts/check-naming-parity.sh) cover naming. | [Microsoft Bicep modules](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/modules) |
| [Automation](scripts) | 14 Bash, PowerShell and jq files across scripts, [pipeline helpers](pipelines/scripts) and [tools](tools), totalling 879 lines | The longest is 153 lines. Review both [setup implementations](scripts/setup) together. Pipeline YAML and diagram generation are counted separately. | [Microsoft IaC guidance](https://learn.microsoft.com/en-us/azure/well-architected/operational-excellence/infrastructure-as-code-design) |

## Requirements

| Tool | Version |
| ---- | ------- |
| Terraform | >= 1.9 (tested with 1.17) |
| hashicorp/azurerm | 5.x |
| hashicorp/azuread | 3.x (API Management modules only) |
| Azure/azapi | 2.x, 2.12+ for `function_app_stack` (`logic_app_trigger_http_request_data`, storage tables in `function_app_stack`) |
| hashicorp/time | 0.12+ (`key_vault` waits for its role assignment to apply) |

## Composite modules (`terraform/modules/composite`)

Ready-made combinations of the basic modules below, organised in three layers:

| Layer | Owns | Module |
| ----- | ---- | ------ |
| shared | Monitoring, Service Bus namespace and topics, shared Key Vault, workload identity | [integration_landing_zone](terraform/modules/composite/integration_landing_zone) |
| workload | Resource group + App Service plan sized per environment | [workload_base](terraform/modules/composite/workload_base) |
| application | One app: resource group, Function App, storage + tables, own Key Vault + secrets, App Insights, its own topic subscriptions and least-privilege roles | [function_app_stack](terraform/modules/composite/function_app_stack) |

[naming](terraform/modules/basic/naming) gives all three layers consistent names.

| Module | What you get |
| ------ | ------------ |
| [integration_landing_zone](terraform/modules/composite/integration_landing_zone) | Resource group, Log Analytics + Application Insights, RBAC Key Vault, Service Bus with queues/topics/subscriptions, shared workload identity with the right roles, diagnostics everywhere |
| [workload_base](terraform/modules/composite/workload_base) | Workload resource group and App Service plan with production/non-production SKU, lock and scaling |
| [function_app_stack](terraform/modules/composite/function_app_stack) | Linux Function App with storage, plan or shared plan, own Key Vault, App Insights, Service Bus subscriptions and sender/receiver roles per topic/subscription (no connection strings) |
| [service_bus_messaging](terraform/modules/composite/service_bus_messaging) | Service Bus namespace with its complete topology from one map |
| [monitoring](terraform/modules/composite/monitoring) | Log Analytics workspace + workspace-based Application Insights |

A complete, tested example that combines them lives in [examples/integration_platform](terraform/examples/integration_platform).

## Networking composites (`terraform/modules/composite/networking`)

Composites that build the network the platform runs in, from the basic network modules
(`terraform/modules/basic/network`): basic for one network resource, composite for a whole network. They take more decisions than a plain composite (address plan, service
endpoints or private endpoints, DNS, hub), so they have their own subfolder of `composite` and a guide:
[docs/networking.md](docs/networking.md).

| Module | What you get |
| ------ | ------------ |
| [integration_network](terraform/modules/composite/networking/integration_network) | Spoke VNet with subnets from one map (VNet integration delegation, service endpoints, NSG per subnet), optional firewall route table, privatelink DNS zones and hub peering |

The example switches between `public`, `service_endpoints` and `private_endpoints` with one variable,
`network_mode`:

| Service endpoints | Private endpoints |
| --- | --- |
| ![Service endpoints](docs/diagrams/integration-network-service-endpoints.png) | ![Private endpoints](docs/diagrams/integration-network-private-endpoints.png) |

## Deployment pipelines (`pipelines/`)

Plan, approve and apply a root module through `dev -> tst -> acc -> prd`, then deploy the function app
code, with OIDC instead of secrets. There is a reusable GitHub workflow
([terraform-deploy.yml](.github/workflows/terraform-deploy.yml)) and Azure DevOps stage templates
([pipelines/azure-devops/templates](pipelines/azure-devops/templates)), each with an example for the
integration platform. Setup and parameters: [pipelines/README.md](pipelines/README.md); connecting them to
Azure step by step, with screenshots: [docs/setup/README.md](docs/setup/README.md).

## Security first

The integration example uses managed identities with Service Bus local authentication and Storage Shared Key
disabled by default. The [connections module](terraform/modules/basic/connections) checks the Service Bus resource
ID against the declared entity type. Senders target a topic or queue and receivers target a subscription or queue.
Function hosts receive three data roles on their host storage account, including Storage Blob Data Owner.
Keep that account dedicated to the host.

Key Vault requires RBAC and defaults to a deny firewall. The example allows purge protection to be disabled
only in `dev` and `tst`. The default [public network mode](docs/networking.md) uses public endpoints for
Functions, SCM, Service Bus, storage and Key Vault. Endpoint availability and data access are separate controls.

**Treat state and saved plans as confidential.** The library includes optional key-based storage, APIM subscriptions
and developer portal credentials. Sensitive outputs include Application Insights connection strings and, when
Shared Key is enabled, the storage account key. Write-only Key Vault arguments protect the destination write.
The source resource can still retain a credential in state. See the [security guide](docs/security/security-first.md)
and [upgrade notes](docs/upgrading.md).

![Declared connections](docs/diagrams/declared-connections.png)

A separate vending pipeline reads [`platform/projects.yaml`](platform/projects.yaml),
creates the resource groups with the shared naming module (identical in Terraform and Bicep) and gives the deploy
identity Contributor on those groups only, the plan identity the custom *Terraform Plan Reader* (Reader plus reading
Function App and slot settings) and the developers their group role. Keep plaintext credentials out of app settings.
The plan and vending identities also have write access to the state container in the
[documented setup](docs/security/pipeline-identities.md). Verify environment approvals, branch checks, service
connection permissions and state access independently before production use.

![Pipeline identities](docs/diagrams/pipeline-identities.png)

The [OAuth API module](terraform/modules/basic/api_management_api) requires app role assignment and validates the
token in APIM. Define each operation with [api_management_api_operation](terraform/modules/basic/api_management_api_operation)
and supply a nonempty `required_roles` list. A caller needs at least one listed role. Review imported operations
separately for policy coverage. Use Key Vault references for secret APIM named values.

![API access with OAuth 2.0](docs/diagrams/apim-oauth-app-roles.png)

### Security checks and evidence

This table maps selected controls to [Microsoft cloud security benchmark v2 (preview)](https://learn.microsoft.com/en-us/security/benchmark/azure/overview)
and the [Well-Architected security checklist](https://learn.microsoft.com/en-us/azure/well-architected/security/checklist).
Live evidence is from the December 14 development run. Recheck each target environment after deployment.

| Control | Assessment | Repository evidence and remaining work | Microsoft guidance |
| --- | --- | --- | --- |
| Service Bus identity | Verified in dev | [SAS refused, sender and receiver scopes recorded](docs/testing/security-evidence.md). [Entity validation](terraform/modules/basic/connections/variables.tf) checks new connections. | [Service Bus authorization](https://learn.microsoft.com/en-us/azure/service-bus-messaging/authenticate-application) |
| Storage identity | Verified in dev | [Both accounts rejected Shared Key](docs/testing/security-evidence.md). [Other hosting options](terraform/modules/composite/function_app_stack/tests/storage.tftest.hcl) still allow keys. | [Prevent Shared Key](https://learn.microsoft.com/en-us/azure/storage/common/shared-key-authorization-prevent) |
| Key Vault firewall and RBAC | Verified in dev | [Vault evidence](docs/testing/security-evidence.md) shows RBAC and Deny. The [module](terraform/modules/basic/key_vault/main.tf) now requires Deny. Review trusted service exceptions. | [Secure Key Vault](https://learn.microsoft.com/en-us/azure/key-vault/general/secure-key-vault) |
| API authorization | Verified in dev | [Orders tests](docs/testing/security-evidence.md) cover invalid tokens and read versus write. Check coverage again for every new operation. | [APIM token validation](https://learn.microsoft.com/en-us/azure/api-management/validate-azure-ad-token-policy) |
| Pipeline authentication | Verified in dev | [Federated credentials](docs/testing/security-evidence.md) were checked for the tested identities. Verify each new service connection. | [Secure Azure Pipelines](https://learn.microsoft.com/en-us/azure/devops/pipelines/security/overview) |
| Privileged access | Partial | [Delegation tests](docs/testing/security-evidence.md) cover seven cases. Review inherited access, group members and the [Secrets Officer exception](terraform/modules/basic/role_catalogue/roles.json). | [RBAC best practices](https://learn.microsoft.com/en-us/azure/role-based-access-control/best-practices) |
| Terraform state and plans | Partial | [Plan and vending identities](docs/security/pipeline-identities.md) have container write access. Verify effective readers, writers and isolation per environment. | [Terraform state in Azure](https://learn.microsoft.com/en-us/azure/developer/terraform/store-state-in-azure-storage) |
| Network isolation | Partial | [Three modes](docs/networking.md) are available. [Private message flow](docs/testing/live-tests.md) still needs an end-to-end test from inside the network. | [Network controls](https://learn.microsoft.com/en-us/azure/well-architected/security/networking) |
| Monitoring and detection | Partial | [Telemetry modules](terraform/modules/composite/monitoring) exist. [APIM gateway log delivery](docs/testing/live-tests.md) and a tested alert path need evidence. | [Threat detection](https://learn.microsoft.com/en-us/azure/well-architected/security/monitor-threats) |
| Incident response | Not visible | [Recorded tests](docs/testing/live-tests.md) do not demonstrate an incident exercise. Link the responsible team's runbook and last exercise. | [Incident response](https://learn.microsoft.com/en-us/azure/well-architected/security/incident-response) |

### Team choices

Keep identity checks, entity scopes, vault firewall rules and secret scanning in every environment.
The following are suggested operating choices. Teams configure [network_mode](terraform/examples/integration_platform/variables.tf)
and [pipeline approvals](pipelines/README.md) separately. See [Microsoft security tradeoffs](https://learn.microsoft.com/en-us/azure/well-architected/security/tradeoffs).

| Scenario | Suggested choice | What the team takes on | Microsoft guidance |
| --- | --- | --- | --- |
| Disposable dev with synthetic data | `public` when permitted, automatic PR checks | No VNet setup. Public endpoints remain reachable subject to authentication and firewalls. Only dev and tst can opt out of purge protection in the example. | [Key Vault networking](https://learn.microsoft.com/en-us/azure/key-vault/general/network-security) |
| Shared integration testing | `service_endpoints` with approved subnets | Provision a VNet and Premium Service Bus. Plan access for deployment agents. Service endpoints protect access to services, while Function ingress needs separate controls. | [Network controls](https://learn.microsoft.com/en-us/azure/well-architected/security/networking) |
| Sensitive production data | Prefer `private_endpoints`, protected main and environment approval | Budget for private DNS, an agent with private access and a client inside the network. Test message delivery and alerting before release. | [Secure Key Vault](https://learn.microsoft.com/en-us/azure/key-vault/general/secure-key-vault) and [pipeline protection](https://learn.microsoft.com/en-us/azure/devops/pipelines/security/overview) |

Rules and changed defaults: [docs/security/security-first.md](docs/security/security-first.md). Pipelines:
[pipeline identities](docs/security/pipeline-identities.md). CI and supply chain: [guardrails](docs/security/guardrails.md).
Upgrading from v0.2: [docs/upgrading.md](docs/upgrading.md).

## Least-privilege role assignments

The pipelines create the role assignments the platform needs (a Function App reading its Service Bus
subscription, its own Key Vault and storage), but the pipeline identity is never *Owner* or
*User Access Administrator*. It holds *Role Based Access Control Administrator* with Microsoft's
[Constrain roles and principal types](https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-principal-types)
condition:

- it can add and remove only the roles of the [role catalogue](terraform/modules/basic/role_catalogue/roles.json),
- only for `Group` and `ServicePrincipal`, never a single `User`,
- Azure itself refuses anything else, and the modules check the same catalogue at `terraform plan`,
- Key Vault uses the RBAC permission model, and `prd` deploys only from `main`.

![Pipelines assign roles, never Owner](docs/images/least-privilege-roles.jpg)

The condition is built from the catalogue by
[`scripts/setup/delegate-role-assignments.sh`](scripts/setup/delegate-role-assignments.sh)
(PowerShell: [`delegate-role-assignments.ps1`](scripts/setup/delegate-role-assignments.ps1)). Roles, risks and Microsoft references:
[docs/security/role-assignments.md](docs/security/role-assignments.md).

## Tested on real Azure

Every change that deploys is planned, approved, applied and destroyed on a real subscription through the same
GitHub Actions and Azure DevOps pipelines, on top of the mocked `terraform test` in CI.
The full list with what each run verified: [docs/testing/live-tests.md](docs/testing/live-tests.md).

**Latest live run: 2026-12-14, Azure DevOps, `dev`, security first** ([every check with a screenshot](docs/testing/security-evidence.md))

Key authentication tests in the deployed example

- ✅ 100 of 100 orders delivered through Service Bus with managed identities only, 0 dead letters
- ✅ A SAS token is refused with 401 (Service Bus local auth off), and the refusal is logged in Log Analytics
- ✅ Storage refuses shared keys; Key Vault runs in RBAC mode with its firewall on Deny
- ✅ Exact data roles: the publisher has only *Data Sender* on its topic, the subscriber only *Data Receiver* on its own subscription

Least-privilege pipelines:

- ✅ The vending pipeline created 4 tagged resource groups and 12 role assignments from `platform/projects.yaml`
- ✅ The deploy identity has *Contributor* on those groups only and nothing on the subscription; the example (37 resources) and both apps deployed, 120 orders, 0 dead letters
- ✅ The plan identity runs as *Terraform Plan Reader* and refreshes every resource; it cannot change anything
- ✅ `rbac-condition-check`: 7 of 7, Azure refuses roles outside the catalogue, a `User`, and the identity itself

OAuth 2.0 for APIs:

- ✅ API Management without a token, with a token for another audience or a malformed one: 401
- ✅ A caller with `Orders.Read`: `GET` 200, `POST` 403; a client without an assigned role gets no token

| | |
| --- | --- |
| ![Service Bus local authentication disabled](docs/testing/evidence/01-servicebus-local-auth-disabled.png) | ![Deploy identity: Contributor on its groups only](docs/testing/evidence/10-vended-group-roles.png) |
| ![A SAS token is refused with 401](docs/testing/evidence/30-servicebus-sas-key-refused.png) | ![Orders.Read: GET 200, POST 403](docs/testing/evidence/35-apim-oauth-app-roles.png) |

**Live run 2026-12-10, Azure DevOps, `dev`, `network_mode` `public` and `private_endpoints`**

- ✅ Plan → approval → apply of the reviewed plan → app deploy → `terraform destroy`, from a feature branch
- ✅ The plan file stays next to the state and is deleted after apply, also after a failed one; never a pipeline artifact
- ✅ Both Function App hosts reach their storage with the managed identity, Shared Key off
- ✅ 200 orders published to the topic and drained by the subscriber, 0 dead letters
- ✅ `private_endpoints`: Service Bus Premium, Key Vault and storage behind private endpoints with private DNS
- ✅ `private_endpoints`: both apps and their SCM (Kudu) sites answer 403 from the internet
- ✅ Code deployed through a temporary SCM rule for the agent, 0 firewall and access rules left afterwards
- ✅ `terraform destroy` removed all 87 resources, nothing left behind

**Earlier live runs**

- ✅ 2026-12-11, Azure DevOps: the pipeline identity cannot give a role to itself (7 of 7 checks)
- ✅ 2026-12-09, Azure DevOps: the pipeline identity can assign only the 8 catalogue roles, only to groups and service principals
- ✅ 2026-12-08, GitHub Actions and Azure DevOps: `service_endpoints` and `private_endpoints`, temporary firewall opening for the agent
- ✅ 2026-12-07, Azure DevOps: first end-to-end run of the stage templates
- ✅ 2026-12-06, GitHub Actions: 10,000 orders through Service Bus, every message verified

**Not tested live yet**

- ⏳ API Management gateway logs to Log Analytics and the Azure Policy layer (next release)
- ⏳ `acc` and `prd` (zone-redundant plan, resource locks)
- ⏳ GitHub Actions deploy job of the current pipeline version (runs from `main` after merge)
- ⏳ Message flow in `private_endpoints` mode (needs a client inside the virtual network)

How the repository measures up against Microsoft's own guidance (Azure Pipelines security, Well-Architected
Framework, Microsoft cloud security benchmark, Azure Verified Modules), including what is still open:
[docs/standards/microsoft.md](docs/standards/microsoft.md).

## Basic modules (`terraform/modules/basic`)

| Area | Modules |
| ---- | ------- |
| Foundation | [naming](terraform/modules/basic/naming), [resource_group](terraform/modules/basic/resource_group), [user_assigned_identity](terraform/modules/basic/user_assigned_identity), [iam](terraform/modules/basic/iam) |
| Monitoring | [log_analytics_workspace](terraform/modules/basic/log_analytics_workspace), [application_insights](terraform/modules/basic/application_insights) |
| Secrets | [key_vault](terraform/modules/basic/key_vault), [key_vault_secret](terraform/modules/basic/key_vault_secret) (read), [key_vault_secrets_put_once](terraform/modules/basic/key_vault_secrets_put_once) |
| Messaging | [service_bus](terraform/modules/basic/service_bus), [service_bus_queue](terraform/modules/basic/service_bus_queue), [service_bus_topic](terraform/modules/basic/service_bus_topic), [service_bus_subscription](terraform/modules/basic/service_bus_subscription) |
| Compute | [service_plan](terraform/modules/basic/service_plan), [function_app_linux](terraform/modules/basic/function_app_linux) |
| Logic Apps | [logic_app](terraform/modules/basic/logic_app), [logic_app_trigger_http_request_data](terraform/modules/basic/logic_app_trigger_http_request_data), [api_connectors/service_bus_managed_identity](terraform/modules/basic/api_connectors/service_bus_managed_identity) |
| API Management | [api_management](terraform/modules/basic/api_management), [api_management_api](terraform/modules/basic/api_management_api), [api_management_api_operation](terraform/modules/basic/api_management_api_operation), [api_management_named_values](terraform/modules/basic/api_management_named_values), [api_management_subscription](terraform/modules/basic/api_management_subscription) |
| Network | [virtual_network](terraform/modules/basic/network/virtual_network), [subnet](terraform/modules/basic/network/subnet), [network_security_group](terraform/modules/basic/network/network_security_group), [route_table](terraform/modules/basic/network/route_table), [virtual_network_peering](terraform/modules/basic/network/virtual_network_peering), [private_dns_zone](terraform/modules/basic/network/private_dns_zone), [private_endpoint](terraform/modules/basic/network/private_endpoint) |
| Storage | [storage_account_public](terraform/modules/basic/storage_account_public), [storage_container](terraform/modules/basic/storage_container), [storage_blob](terraform/modules/basic/storage_blob) |

Every module has a README with a usage example and generated inputs/outputs.

## Use a module in your own root module

```hcl
terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id

  # azurerm 5.x does not register Resource Providers automatically any more.
  resource_providers_to_register = ["Microsoft.KeyVault", "Microsoft.ServiceBus", "Microsoft.OperationalInsights", "Microsoft.Insights", "Microsoft.ManagedIdentity"]
}

module "landing_zone" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/composite/integration_landing_zone?ref=main"

  workload    = "integration"
  environment = "dev"
  location    = "westeurope"
  name_suffix = "01"
}
```

## Conventions

* Modules contain no `provider` or `backend` blocks. Configure providers and state in your root module.
* Every module declares its provider requirements in `versions.tf`.
* Inputs that switch a resource on (`count`) take objects or explicit booleans (for example `diagnostics_enabled`),
  so plans work when the dependency is created in the same apply.
* Secure defaults: Entra ID only (no local auth, shared keys or key outputs), TLS 1.2+, HTTPS only, no public blob
  access, no FTP/basic publishing, Key Vault RBAC with its firewall on Deny.

## Development

```bash
./scripts/validate.sh   # terraform fmt -check, init + validate every module, terraform test for the examples
./scripts/docs.sh       # regenerate the inputs/outputs tables with terraform-docs
./scripts/security-scan.sh  # gitleaks + Checkov, the same as the security job in CI
pre-commit install      # optional: run fmt, validate and docs on every commit
```

Writing a new module with Claude? The repo skills in [`skills/`](skills) (`azure-terraform-module`,
`azure-bicep-module`) describe the conventions; [CLAUDE.md](CLAUDE.md) points to them. `.claude/skills/` links
to the same folders, so Claude Code picks them up in this repository.

### Use the skills in your own repository

The skills install into Claude Code, Cursor, Copilot and other agents with the
[skills CLI](https://github.com/vercel-labs/skills):

```bash
npx skills add rozekszymon/azure-integration-platform                        # pick skills and agents
npx skills add rozekszymon/azure-integration-platform --skill azure-terraform-module
```

They describe this repository's layout (`terraform/modules/basic|composite`, the `naming` module,
`scripts/validate.sh`). In your own repository, keep the hard rules and the azurerm schema check, and replace the
layer table, naming and validation commands with yours.

The [terraform workflow](.github/workflows/terraform.yml) runs the same checks on every pull request. The example
tests use `mock_provider`, so they need no Azure credentials.

## Support

- Questions, bugs or a module you need: [open an issue](https://github.com/rozekszymon/azure-integration-platform/issues).
- If this saves you a week of Terraform, **a star** helps other Azure engineers find it.

## Creator

Made with ❤️ by **Szymon Rożek**, .NET and Azure integration engineer, built in public.

- X: [@szymon_rozek](https://x.com/szymon_rozek)
- LinkedIn: [Szymon Rożek](https://www.linkedin.com/in/szymon-rozek-2455b4156/)
- GitHub: [@rozekszymon](https://github.com/rozekszymon)
- Claude Code skills for .NET and Azure: [claude-skills](https://github.com/rozekszymon/claude-skills)
