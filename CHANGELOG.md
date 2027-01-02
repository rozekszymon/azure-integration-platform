# Changelog

All notable changes to this repository. Versions follow [Semantic Versioning](https://semver.org/).

## Unreleased

### Look

- New banner, least-privilege picture and all ten diagrams on black, with the colours in `scripts/diagrams/make.py`. The
  content of the diagrams is unchanged.

### Security first

Breaking. Upgrade steps: [docs/upgrading.md](docs/upgrading.md). Rules and changed defaults:
[docs/security/security-first.md](docs/security/security-first.md).

- No keys: Service Bus `local_auth_enabled` and Storage `shared_access_key_enabled` default to `false`, Storage uses
  Entra ID by default, and no module outputs a key, SAS or connection string any more (`service_bus`,
  `service_bus_messaging`, `storage_account_public`, `storage_blob`, `log_analytics_workspace`,
  `application_insights`, `monitoring`).
- Declared connections: new `basic/connections` turns `from`/`to`/`kind`/`can` into one exact data role on one
  resource (Data Sender on a topic, Data Receiver on a subscription, never namespace-wide). `function_app_stack`
  takes `connections` instead of `namespace_roles`. The landing zone's shared identity is off and gets no roles.
- Secrets: written with write-only `value_wo` from ephemeral variables (Terraform >= 1.11), never in plan or state
  (`function_app_stack` `key_vault_secret_names`, `key_vault_secrets_put_once`, `key_vault_secret`). The example no
  longer writes a placeholder secret.
- `key_vault`: purge protection on, 90 days retention, firewall Deny by default, no template deployment, the deployer
  gets Secrets Officer only where Terraform writes secrets.
- Pipelines: resource group vending (`terraform/platform/resource_groups`, `platform/projects.yaml`,
  `pipelines/azure-devops/resource-groups.yml`, `scripts/setup/delegate-resource-group-vending.sh`/`.ps1`). The
  vending identity can only create groups and assign *Contributor*, *Reader* or *Terraform Plan Reader* to listed
  principals; it cannot delete groups or assign to itself. The deploy identity gets *Contributor* on its groups only;
  the plan identity gets the custom *Terraform Plan Reader* (Reader plus Function App settings read, which plain
  Reader is refused on during refresh). Owner and cost tags on every group. `prd` deploys only from `main` in the
  Deploy stage too.
- APIs: `api_management_api` uses OAuth 2.0 app roles (`app_roles`, `callers`, assignment required,
  `validate-azure-ad-token`); `api_management_api_operation` checks `required_roles` per operation (403). No
  authorization server client secret, no Graph application permissions, no subscription key output.
- Guardrails: `scripts/security-scan.sh` (gitleaks on files and history, Checkov on Terraform and workflows) runs
  in CI, every action is pinned to a commit SHA (Dependabot updates them), root modules commit
  `.terraform.lock.hcl` and pipelines init with `-lockfile=readonly`, CODEOWNERS on roles and pipelines.
- Bicep `naming` module with the same names as Terraform (`scripts/check-naming-parity.sh`).
- Skills: both module skills start with a *Security first* section.
- Diagrams: pipeline identities, declared connections, API OAuth app roles, guardrails (draw.io + PNG).
- Tested live in Azure DevOps on `dev` (2026-12-14), with screenshots in
  [docs/testing/security-evidence.md](docs/testing/security-evidence.md): 100 of 100 orders keyless, SAS
  refused with 401, shared key refused, exact Sender/Receiver roles; vending created 4 groups and 12 assignments, the
  example deployed with Contributor on the groups only, 120 orders, `rbac-condition-check` 7/7, plan with *Terraform
  Plan Reader*; API Management 401 without or with a wrong token, `Orders.Read` GET 200 and POST 403.
- Next release, after their own live tests: Azure Policy assignments and API Management gateway logs.

### Earlier unreleased changes

- Docs: README and lessons wording cleaned up (plain labels instead of bold ones, first person). No change to code or modules.
- Breaking (security): the pipeline identity can no longer give a role to itself. The condition on its *Role Based
  Access Control Administrator* role adds `PrincipalId ForAnyOfAllValues:GuidNotEquals {self}` to both the add and
  the remove branch; only catalogue roles marked `self_assignable` (*Key Vault Secrets Officer*, which Terraform
  gives the deployer on the vaults it writes) are allowed for itself. Before, it could give itself *Storage Blob Data
  Owner* on the state account. Re-run `scripts/setup/delegate-role-assignments.sh` (`.ps1`) to update an existing
  assignment. `rbac-condition-check.yml` proves it with 7 tries.
- Breaking: `workload_base` no longer locks `acc`/`prd` resource groups by default (`lock_production = false`).
  Creating a lock needs `Microsoft.Authorization/locks/*`, which the pipeline identity (Contributor + conditioned RBAC
  Administrator) does not have, so the first apply in `acc`/`prd` failed. The subscription owner locks the groups
  with the new `scripts/setup/lock-resource-groups.sh` (`.ps1`). A *CanNotDelete* lock also blocks deleting role
  assignments in the group: remove it before an apply that replaces resources.
- Tested live in Azure DevOps on `dev`: condition updated, `rbac-condition-check` 7/7 (5 refused, 2 allowed), lock
  script refused a delete with `ScopeLocked` and removed cleanly, `deploy-example` applied the full example (51 resources) with the new condition, 100 of 100 orders delivered, 0 dead letters.

- Docs: [docs/testing/live-tests.md](docs/testing/live-tests.md) lists every live test on Azure and what it
  verified; [docs/standards/microsoft.md](docs/standards/microsoft.md) maps the repository to Microsoft's guidance
  (Azure Pipelines security, Well-Architected Framework, cloud security benchmark, Azure Verified Modules) with what
  is still open. README section *Tested on real Azure*.
- Tested live in Azure DevOps on `dev`, `network_mode` `public` then `private_endpoints`: plans written to and
  removed from the state container (also after a failed apply), both hosts running on managed identity storage with
  Shared Key off, 200 orders published and drained without dead letters, in `private_endpoints` both apps and SCM
  sites answer 403 from the internet while the pipeline deployed the code through a temporary SCM rule, no IP rules
  left behind. Lessons: `docs/lessons/README.md`.
- Plans no longer leave the state container. Both pipelines store the plan file next to the state
  (`plans/<state key>/<run>.tar`, Entra ID only) instead of a workflow or pipeline artifact, because a plan holds
  secret values in cleartext and anyone with read access to a public repository can download its artifacts. The
  deploy job fetches it before `terraform init` (same lock file), applies it and deletes it; a lifecycle rule on
  `tfstate/plans/` removes plans that were never applied (`docs/setup/README.md`). The plan identity needs write
  access to the state container. Azure DevOps still publishes the readable `plan.txt` (artifact `plan_<stage>`).
  `terraform-deploy` input `plan_retention_days` is no longer used.
- GitHub run summary lists only resource addresses and actions, no attribute values. `tf_vars` keys must be
  variable names and values are written to `GITHUB_ENV` with a random delimiter.
- Breaking: `function_app_stack` connects the Functions host to its storage with the managed identity by default
  (`storage_uses_managed_identity = true`, Storage Blob Data Owner, Queue and Table Data Contributor). Shared Key is
  off on Dedicated plans and stays on for Consumption and Elastic Premium (Azure Files content share);
  `storage_shared_access_key_enabled` defaults to null for that choice. Set `storage_uses_managed_identity = false`
  to keep the access key. Root modules that refresh the storage data plane need `storage_use_azuread = true` or
  `data_plane_available = false`.
- `function_app_linux` and `function_app_stack` control the SCM (Kudu) site: `scm_use_main_ip_restriction`
  (default true, so the SCM site follows the app's access restrictions), `scm_ip_restrictions`,
  `scm_ip_restriction_default_action`, and `function_app_stack` takes `ip_restriction_default_action`. New output
  `inbound_access`. Fixes `ip_restrictions` without `headers`, which failed with a null `for_each`.
- Example, `network_mode = private_endpoints`: both apps and their SCM sites deny all public traffic (private
  endpoint traffic is not subject to access restrictions), and the private endpoint subnet's NSG admits only the
  app subnet on 443 and 5671-5672. New output `deployer_scm_sites`; the pipelines allow the agent IP on those SCM
  sites for the code deploy only (`deployer-firewall.sh open-scm|close-scm`). Callers of the publisher, such as the
  load test, must run inside the network in that mode.
- Breaking: `function_app_stack.service_plan_sku` has no default any more (was `Y1`; Linux Consumption retires on
  30 September 2028) and is required with `service_plan_name`. Consumption detection is case-insensitive
  everywhere. `TableStorage__ServiceUri` comes from the account's table endpoint. The app's storage sends metrics
  to the workspace when diagnostics are on; resource logs with `storage_diagnostic_logs_enabled`.
- `function_app_stack` and the example require `Azure/azapi >= 2.12` for the `moved` block from
  `azurerm_storage_table`. Run a plan before applying it to an environment that already has tables.
- `key_vault` waits `role_propagation_wait` (default 60 s) after creating the deployer's Secrets Officer assignment,
  so the first secret write does not fail with 403. Adds the `hashicorp/time` provider to `key_vault`,
  `integration_landing_zone`, `function_app_stack` and the example.
- `integration_landing_zone`: `service_bus_queues` and `service_bus_topics` are typed like `service_bus_messaging`.
- `workload_base`: `production_zone_worker_count` (default 3) sets the instances of a zone-balanced plan, new output
  `zone_balancing_enabled`. The example's `prd.tfvars` turns on `production_zone_redundant`; azurerm replaces a plan
  when zone balancing is turned on later.
- `delegate-role-assignments.sh` and `.ps1` check the actions of every unconditioned role on the identity, custom
  roles included (role assignment or role definition write, elevate access), not only three role names.

- Least-privilege role assignment by the pipelines, tested live on Azure: the pipeline identity holds *Role Based
  Access Control Administrator* with Microsoft's *Constrain roles and principal types* condition (add and remove),
  limited to the 8 data roles of the new role catalogue (`terraform/modules/basic/role_catalogue/roles.json`) and to
  `Group` and `ServicePrincipal`. `scripts/setup/delegate-role-assignments.sh` (and `.ps1` for Windows) builds the
  condition from the catalogue, checks the role IDs against Azure and fails if the identity still holds Owner or
  User Access Administrator. `pipelines/azure-devops/rbac-condition-check.yml` proves it from the identity itself.
  The modules check the same catalogue at plan time (`iam`, `key_vault`, `function_app_stack`, plus
  `scripts/check-role-catalogue.sh` in CI). Docs with risks and a diagram: `docs/security/role-assignments.md`,
  README section *Least-privilege role assignments*.
- `prd` deploys only from `main`: `main_only_environments` in `terraform-deploy.yml`, `MainOnlyStages` in the Azure
  DevOps stages.
- Breaking: `iam` requires `principal_type` (`Group` or `ServicePrincipal`) and a catalogue role. `key_vault` now
  defaults to `enable_rbac = true`, and `secret_readers` / `secret_administrators` are groups by default
  (`secret_principal_type`).
- Skills (`skills/azure-terraform-module`, `skills/azure-bicep-module`) and `CLAUDE.md` state the role catalogue as
  the allow-list: roles only from `roles.json`, only `Group` or `ServicePrincipal`, a new role goes into the
  catalogue and the condition first, never roles that can grant roles.

- Pipelines open the data-plane firewalls to the runner's IP only for the apply: `pipelines/scripts/deployer-firewall.sh
  open|close` reads the example output `deployer_firewalls` (storage accounts and Key Vault), adds the runner's
  public IP before `terraform apply` and removes it afterwards, also when the apply fails. GitHub Actions:
  `terraform-deploy` input `open_data_plane_firewalls` (on in `deploy-example` for non-public modes). Azure DevOps:
  `OpenDataPlaneFirewalls`, plus `NetworkMode` and a `TfVars` object for non-secret run variables. Tested live in
  Azure DevOps: opened and closed on three resources, 0 IP rules left.
- `function_app_stack` sets `WEBSITE_RUN_FROM_PACKAGE`, `WEBSITES_ENABLE_APP_SERVICE_STORAGE` and
  `WEBSITE_ENABLE_SYNC_UPDATE_SITE` itself on non-Consumption plans, plus `WEBSITES_CONTAINER_START_TIME_LIMIT=600`,
  so the deploy task changes no setting and does not restart the app mid deploy.
- Example: `non_production_plan_sku`, default `B2` (was B1): two .NET apps on one B1 plan failed deploys.
- `function_app_stack`: `always_on` now defaults to on for Dedicated plans (B, S, P SKUs) and off for Consumption
  (`Y1`) and Elastic Premium (`EP*`). Without it an idle host on a Dedicated plan does not wake up for Service Bus
  messages. New input `existing_service_plan_sku` and output `always_on`; set `always_on = false` to keep the old
  behaviour. The example's plan test checks it.
- `docs/networking.md`: a VNet-integrated agent pool (self-hosted or Managed DevOps Pools) is the production path
  for deploying into a locked-down network.

- `integration_network` moves to `terraform/modules/composite/networking/integration_network`, so the repository
  keeps one basic/composite split. Update the `source` path if you already use it; resource addresses don't change.

- Networking, tested live on Azure: 7 basic network modules (`virtual_network`, `subnet`,
  `network_security_group`, `route_table`, `virtual_network_peering`, `private_dns_zone`, `private_endpoint`) and
  `integration_network` in `terraform/modules/composite/networking` (spoke VNet, subnets from one map, NSG per
  subnet, optional firewall route, privatelink DNS zones, hub peering). Guide with diagrams: `docs/networking.md`.
- `integration_landing_zone`, `function_app_stack`, `service_bus` and `service_bus_messaging` take network inputs:
  Service Bus network rules, storage and Key Vault firewalls, VNet integration and private endpoints.
- Example: `network_mode` = `public` (default), `service_endpoints` or `private_endpoints`, with a plan test per mode.
  `deploy-example` takes it as an input; `terraform-deploy` gets a `tf_vars` input for non-secret run variables.
- `function_app_stack` creates its storage tables with `azapi_resource` (Azure Resource Manager only), so the
  pipeline still owns them behind a storage firewall. Adds the `Azure/azapi` provider to the module and a `moved`
  block from `azurerm_storage_table`; run a plan before applying it to an environment that already has tables.
- CI and `scripts/validate.sh` run `terraform test` in every folder that has tests.
- Skills: `azure-terraform-module` learns the networking kind and rules; `azure-bicep-module` the networking folder.
- Lessons: networking rules from the live test.

- README: new banner in the project brand, badges for Azure, .NET and stars, a support and creator section, and a
  link to the companion [claude-skills](https://github.com/rozekszymon/claude-skills) repository.

## 0.2.0 (2026-12-07)

- README: diagram, a 3-command quickstart that runs `terraform test` without Azure credentials, and an animation of
  the real test output from CI. `CONTRIBUTING.md` and issue forms for bugs and module requests.
- Skills moved to `skills/<name>/SKILL.md`, the layout skills.sh indexes. `.claude/skills/` links to the same
  folders, so Claude Code still loads them in this repository.
- Load test script: the backlog query returns active and dead-letter counts on one line, so the dead-letter
  column is filled again.
- Azure DevOps example: download the app artifacts by name. The first end-to-end run planned and applied
  (0 added, 1 changed) but found no app package to deploy; the stage now downloads `app-Publisher` and
  `app-Subscriber` explicitly.
- Lessons: Azure DevOps artifact downloads, secret values per environment, agent queue time; the cost of explicit settlement on a single consumer instance, and what a load script must verify.

## 0.1.0 (2026-12-06)

First public release.

- Terraform modules for Azure integration platforms: 26 basic modules (one resource each) and 5 composites
  in three layers (shared `integration_landing_zone`, workload `workload_base`, application
  `function_app_stack`), plus `service_bus_messaging` and `monitoring`. azurerm 5.x, Terraform 1.9 or later.
- `terraform/examples/integration_platform` with a mocked plan test.
- GitHub Actions: reusable `terraform-deploy.yml` (OIDC, plan, approval, apply of the saved plan, function app
  deploy) and `deploy-example.yml`. Deployed and load tested on a real Azure subscription.
- Azure DevOps stage templates and an example pipeline (workload identity federation). Validated, not yet run
  end to end on Azure DevOps.
- Sample .NET 10 isolated function apps (publisher and subscriber) with build-enforced analyzers and xUnit tests,
  and a Service Bus load test script.
- Setup guide with screenshots, draw.io diagrams, lessons from the live tests, and Claude Code skills for
  writing Terraform and Bicep modules.
- Bicep: folder layout and skill only; modules to follow.
