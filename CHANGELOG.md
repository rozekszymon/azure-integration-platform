# Changelog

All notable changes to this repository. Versions follow [Semantic Versioning](https://semver.org/).

## Unreleased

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
