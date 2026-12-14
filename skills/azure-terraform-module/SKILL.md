---
name: azure-terraform-module
description: Create or update Azure Terraform modules (basic and composite, including networking) with azurerm 5.x, shared/workload/application layers, plan-time-safe count and for_each, terraform-docs and mocked terraform tests.
---

# Azure Terraform modules (azure-integration-platform)

Use this when adding or changing a module under `terraform/modules/`, or an example under `terraform/examples/`.

## Security first

Security wins over convenience and over "the template did it this way". It decides before every other rule here.

* **Identity, not secrets.** Every connection between resources is managed identity plus an RBAC role. No account keys, connection strings with keys, SAS tokens or passwords in outputs, app settings, variables or pipelines. Where a service still needs a secret, the module puts it in Key Vault behind a reference and the README says why it cannot be identity-based yet.
* **Turn the key paths off.** Storage `allowSharedKeyAccess`/`shared_access_key_enabled` false, Service Bus, Event Hubs and Cosmos DB `disableLocalAuth`/`local_authentication_enabled` false, SQL Entra-only, Key Vault RBAC mode, basic publishing credentials off.
* **Azure Functions.** `AzureWebJobsStorage__accountName` (plus Storage Blob Data Owner, and Queue Data Contributor for queue triggers or Durable) instead of `AzureWebJobsStorage`; no `AzureWebJobsDashboard`; Flex Consumption (or a dedicated plan) instead of the Azure Files content share, whose connection string cannot use an identity on Consumption or Elastic Premium.
* **Least privilege.** The smallest built-in role at the smallest scope (the resource, not the resource group or subscription); data roles for data, never Owner or Contributor for an app.
* **Exact data roles, declared.** Each connection is declared (`from`, `to`, `kind`, `can`) and gets only its data role on the narrowest resource: sending to a topic is Azure Service Bus Data Sender on that topic, receiving is Data Receiver on that subscription, never both "just in case" and never namespace-wide. Roles come from the role catalogue; a missing one is added there, never replaced by a key.
* **Network deny by default.** Key Vault, Storage and Service Bus start with `default_action = Deny` (or no public endpoint); open them only to our own subnets and private endpoints, or to a pipeline agent's IP for the time of a run.
* **Pipelines get the least.** Separate identities for plan (Terraform Plan Reader: Reader plus reading app settings, on the environment's resource groups) and apply (Contributor on those resource groups only, conditioned RBAC Administrator), federated credentials only for protected environments, production only from `main`.
* **APIs use OAuth 2.0 with app roles.** One app registration per API with roles such as `Orders.Read` / `Orders.Write`, `app_role_assignment_required = true`, callers assigned only the roles they need, and API Management `validate-azure-ad-token` checking the audience, the allowed clients and the role per operation. A subscription key is never the authentication.
* **Secrets stay out of state.** Write-only arguments (`value_wo`) and ephemeral variables for the few secrets left; Key Vault with purge protection outside short-lived test environments.
* **Never leak.** No keys, connection strings or tokens as module outputs; nothing secret in examples, docs, screenshots or commits.
* **Say it when you see it.** A key, connection string or over-broad role found in passing is flagged with its identity-based replacement, even outside the task.

## 1. Pick the kind of module

| Kind | Folder | Rule |
| ---- | ------ | ---- |
| **basic** | `terraform/modules/basic/<name>` | One Azure resource (plus its diagnostic setting, locks or tightly bound child resources). No `module` blocks. |
| **composite** | `terraform/modules/composite/<name>` | Combines basic modules (and other composites) into a stack or a layer. Contains wiring and role assignments, little raw resource code. |
| **composite (networking)** | `terraform/modules/composite/networking/<name>` | A composite that builds network: VNet, subnets, NSGs, routes, private DNS, peering, from the basic modules in `terraform/modules/basic/network`. Follow section 4 as well. |

Composites follow three layers. Put new functionality in the layer that owns it:

* **shared** (`integration_landing_zone`): monitoring, Service Bus namespace and **topics**, shared Key Vault, workload identity.
* **workload** (`workload_base`): workload resource group + App Service plan sized per environment (production SKU, lock and scaling for `acc`/`prd`).
* **application** (`function_app_stack`): one app with its own resource group, storage (+ tables), optional dedicated Key Vault and App Insights, its **own topic subscriptions**, least-privilege roles.

Names come from `terraform/modules/basic/naming`. Extend it before you hard-code a name pattern.

## 2. File layout (every module)

```
versions.tf   terraform { required_version = ">= 1.9"  required_providers { ... } }
main.tf       resources / module calls, locals at the top
variables.tf  every variable has type + description; defaults only when safe
outputs.tf    id, name and anything callers wire into other modules
README.md     title, one-paragraph description, Usage block, then terraform-docs markers
```

`versions.tf` for azurerm modules:

```hcl
terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0, < 6.0"
    }
  }
}
```

Add `azuread` (`>= 3.0, < 4.0`), `azapi` (`>= 2.0, < 3.0`), `random` or `local` only when used. A module that creates nothing (like `naming`) only sets `required_version`.

## 3. Hard rules

* **No `provider` or `backend` blocks in modules.** They live in root modules and examples only.
* **Plan-time known `count` / `for_each`.** Never write `count = var.some_id == null ? 0 : 1` when the ID can come from a resource in the same apply: with azurerm that fails with *Invalid count argument*. Instead use one of:
  * an explicit bool: `diagnostics_enabled`, `vnet_integration_enabled` (pattern: `local.x_enabled = var.x_enabled != null ? var.x_enabled : var.x_id != null`),
  * an **object** input (`key_vault = { id = ..., uri = ... }`), because the nullness of an object literal is known even when its attributes are not,
  * a known name (`count = var.service_plan_name != null ? 1 : 0`),
  * static map keys (`for_each = { orders = module.lz.topic_ids["orders"] }`).
* **No `depends_on` on module calls** that contain data sources. It defers every data source to apply time and breaks `for_each`. Pass IDs instead (for example `topic_id` instead of `topic_name` when the topic is created in the same apply).
* **No `check` blocks on values that can be unknown at plan time.** Use them only for plain input validation.
* Never use secret values as `for_each` keys: `for_each = nonsensitive(toset(keys(var.secrets)))`.
* Keep resource addresses stable. When you rename or move a resource, add a `moved {}` block.
* Secure defaults: TLS 1.2+, `https_only`, no public blob access, FTP and basic publishing off, RBAC Key Vault, managed identity over connection strings.
* Diagnostics: `azurerm_monitor_diagnostic_setting` with `enabled_log` / `enabled_metric` from `azurerm_monitor_diagnostic_categories`, gated by `diagnostics_enabled`.
* Role assignments: least privilege at the narrowest scope (Service Bus **Data Receiver on the subscription**, **Data Sender on the topic**, Key Vault Secrets User on the vault). Set `principal_type = "ServicePrincipal"` and `skip_service_principal_aad_check = true` for new identities.
* **Role catalogue.** The pipeline identity may add and remove only the roles in
  `terraform/modules/basic/role_catalogue/roles.json`, and only for `Group` or `ServicePrincipal`
  (RBAC Administrator with Microsoft's *Constrain roles and principal types* condition). Every module that assigns
  roles reads `module "role_catalogue"` and has a `precondition` on the role and on `principal_type`, so a wrong
  role fails at plan, not at apply. `principal_type` is required: never `User`, never left empty.
* **New role.** Add it to `roles.json` (name + GUID from
  [Azure built-in roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles)), run
  `./scripts/check-role-catalogue.sh`, then rerun `scripts/setup/delegate-role-assignments.sh` for every
  environment so the condition matches. Never add Owner, User Access Administrator, RBAC Administrator or any
  role that can grant roles. See `docs/security/role-assignments.md`.
* Every resource that supports it takes `tags = var.tags` (`map(string)`, default `{}`).
* Breaking input changes go in `CHANGELOG.md` under the new version, with the upgrade step.
* The repo is public: never put client names, IP ranges, tenant, subscription or group IDs in modules, examples or docs.

## 4. Networking rules

Read `docs/networking.md` before touching network modules or the network inputs of the composites.

* **Two ways to lock services to a VNet.** Option A: service endpoints on the subnet *and* the subnet in each
  service firewall (cheap, no DNS). Option B: private endpoints in their own subnet, public access off, a
  `privatelink.*` zone per service with a DNS zone group and VNet links (private IPs, more cost). Support both
  through inputs (`network_rule_set`, `network_rules`, `private_endpoint = { subnet_id, private_dns_zone_ids, ... }`),
  never by forking a module.
* **VNet integration:** one App Service plan per integration subnet, delegated to `Microsoft.Web/serverFarms`,
  `/26` or larger, `vnet_route_all_enabled = true`. Gate it with a bool (`vnet_integration_enabled`), not with
  `subnet_id != null`.
* **Service Bus needs Premium** for VNet rules and private endpoints: add a `check` on the static SKU input.
* **The deployer is outside the network.** A hosted runner gets 403 from any data plane behind a firewall:
  * set `features { storage { data_plane_available = false } }` in the root module,
  * create storage tables (and queues/containers) through Azure Resource Manager with `azapi_resource`
    (`Microsoft.Storage/storageAccounts/tableServices/tables`), not `azurerm_storage_table`,
  * anything Terraform must write into a data plane (Key Vault secrets) needs a reachable vault or an agent
    inside the network (self-hosted runner or Managed DevOps Pool).
* **Subnets come from one map** with static keys (`subnets = { app = {...}, private-endpoints = {...} }`), so
  NSGs, delegations and route associations use plan-time known `for_each`.
* **Peering is two resources.** Spoke to hub with the spoke; hub to spoke only behind a flag
  (`create_reverse_peering`) because it needs write access to the hub.
* Test every network mode in the example's `tests/plan.tftest.hcl` (one `run` per mode) and live on a real
  subscription before porting.

## 5. Check the azurerm schema before writing arguments

azurerm 5.x removed many deprecated arguments, for example:

* `metric` → `enabled_metric`; `retention_policy` was removed.
* `enable_rbac_authorization` → `rbac_authorization_enabled`.
* `storage_account_name` → `storage_account_id` / `storage_container_id`.
* Service Bus `enable_*` → `*_enabled`.

Read the resource page in `hashicorp/terraform-provider-azurerm` (`website/docs/r/<resource>.html.markdown`) and the 5.0 upgrade guide (`website/docs/guides/5.0-upgrade-guide.html.markdown`) instead of relying on memory.

## 6. Docs, example and tests

1. Write the README header by hand: title, description, a `## Usage` block with `source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/<kind>/<name>?ref=main"`, then the markers:
   ```
   <!-- BEGIN_TF_DOCS -->
   <!-- END_TF_DOCS -->
   ```
2. Run `./scripts/docs.sh` to fill in the inputs and outputs tables (terraform-docs, config in `.terraform-docs.yml`).
3. Add the module to the tables in the root `README.md`.
4. For composites, wire the module into `terraform/examples/integration_platform` and extend `tests/plan.tftest.hcl`. It plans against `mock_provider "azurerm"`, so no Azure credentials are needed, and it catches unknown-at-plan `count`/`for_each`. Assert on names and SKUs.
5. Run `./scripts/validate.sh`: `fmt -check`, then `init -backend=false` + `validate` per module, then `terraform test`. CI (`.github/workflows/terraform.yml`) runs the same checks plus a terraform-docs drift check.

## 7. Pull request

Open the PR from a branch, never on main. List the breaking changes, and the validation you ran.
