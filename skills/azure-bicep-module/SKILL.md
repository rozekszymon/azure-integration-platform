---
name: azure-bicep-module
description: Create or update Azure Bicep modules (basic and composite, including networking) with shared/workload/application layering and the same conventions as the Terraform modules.
---

# Azure Bicep modules (azure-integration-platform)

Use this when adding or changing Bicep under `bicep/`. Keep the Bicep and Terraform modules conceptually the same: same layers, same names, same secure defaults. That way a reader can compare them side by side.

## 1. Layout

```
bicep/
  bicepconfig.json        linter rules + module aliases
  modules/
    basic/<name>/         one resource type (+ diagnostics, locks, child resources)
      main.bicep
      main.json           not committed (build output)
      README.md
      tests/main.test.bicep   minimal deployment used by `bicep build` / what-if
    composite/<name>/     combines basic modules into a stack or layer
    composite/networking/<name>/   network composites (VNet, subnets, NSGs, private DNS, peering);
                          follow the networking rules in the azure-terraform-module skill (section 4)
  examples/<name>/        full deployment: main.bicep + environments/<env>.bicepparam
```

**basic** modules contain no `module` references to other repo modules. **composite** modules reference basic modules by relative path (`'../../basic/key-vault/main.bicep'`). When the modules are published to a registry (`br/<alias>:<path>:<version>`), the same basic/composite split maps to "ingredients" and "recipes".

## 2. Layers (same as Terraform)

* **shared** (`targetScope = 'subscription'`): shared resource group, Log Analytics + Application Insights, Service Bus namespace and **topics**, API Management, shared Key Vault.
* **workload**: workload resource group + App Service plan. The SKU follows the environment: `contains(['acc', 'prd'], environment) ? prodSku : nonProdSku`.
* **application** (`infra` + `application` deployments):
  * `infra.bicep` (subscription scope): the app's resource group, Function App or API on the workload plan (`existing` reference), storage (+ tables), dedicated Key Vault, its **own topic subscriptions** on the shared namespace, and role assignments: **Data Receiver on each subscription**, **Data Sender on each topic**, Key Vault Secrets Officer for the dev team only in `dev`, and an APIM product subscription.
  * `application.bicep`: app settings and Key Vault secrets (`@secure()` params, .NET style names `Section--Key`). It also sets `ServiceBus__fullyQualifiedNamespace` and the table service URI as app settings.

## 3. Conventions

* A **naming** module (exported functions via `@export()` + `import`) returns `shared`, `workload` and `application` names from one `NamesInput` type (`workloadName`, `environment { id, short }`, `applicationName`). Never hard-code names in other modules. Patterns match `terraform/modules/basic/naming`: `rg-<workload>-<env>`, `asp-<workload>-<env>`, `func-<workload>-<app>-<env>`, `kv<workload><app><env>` (max 24), `st...` (max 24).
* `targetScope` is explicit. Cross-scope references use `existing` with `scope: resourceGroup(name)`.
* User-defined types (`type X = {...}`) for every object parameter, with `@description` on parameters and type members.
* `@secure()` on secrets; never output secrets.
* Environments: `environments/shared.bicepparam` holds common values and `environments/<env>.bicepparam` uses `extends 'shared.bicepparam'`.
* Role assignments: `name: guid(scope.id, principalId, roleDefinitionId)`, `principalType: 'ServicePrincipal'` for managed identities, built-in role **IDs** from a shared `roledefinitions` export, not names.
* **Role catalogue.** Assign only roles listed in `terraform/modules/basic/role_catalogue/roles.json` (one catalogue
  for Terraform and Bicep) and only to `Group` or `ServicePrincipal` (`principalType` is required, never `User`).
  The pipeline identity's RBAC Administrator condition rejects anything else at deploy time. A new role goes into
  `roles.json` first, then the condition is rebuilt with `scripts/setup/delegate-role-assignments.sh`. See
  `docs/security/role-assignments.md`.
* Secure defaults: `minimumTlsVersion: 'TLS1_2'`, `httpsOnly: true`, `ftpsState: 'Disabled'`, basic publishing credentials off, `allowBlobPublicAccess: false`, Key Vault `enableRbacAuthorization: true`, managed identity instead of connection strings, diagnostics to Log Analytics.
* Use current API versions and check them in the Azure resource reference (`learn.microsoft.com/azure/templates/<provider>/<type>`). Enable linter rules such as `use-recent-api-versions` in `bicepconfig.json`.
* The repo is public: never put client names, IP ranges, tenant, subscription or group IDs in modules, examples or docs. Pass them as parameters.

## 4. Docs and checks

1. Each module's `README.md`: title, description, a usage snippet (relative path and registry form), and parameter/output tables. Generate the tables with `bicep generate-params`, or keep them in sync by hand.
2. Run `bicep lint` and `bicep build` for every module, and `bicep build-params` for every `.bicepparam`.
3. Optionally run `az deployment sub what-if` against a sandbox subscription for examples. This is never needed for a PR.
4. CI: extend `.github/workflows/` with a Bicep job (install Bicep, `bicep lint` + `bicep build` over `bicep/**/main.bicep`).
5. Mirror any new Terraform composite in Bicep (or the reverse), and mention it in both READMEs.

## 5. Pull request

Open the PR from a branch, never on main. Say which layer the change belongs to and how you validated it.
