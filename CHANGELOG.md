# Changelog

All notable changes to this repository. Versions follow [Semantic Versioning](https://semver.org/).

## Unreleased

- README: new banner in the project brand, badges for Azure, .NET and stars, a support and creator section, and a
  link to the companion [claude-skills](https://github.com/rozekszymon/claude-skills) repository.
- Networking: seven basic modules in `terraform/modules/basic/network` (`virtual_network`, `subnet`,
  `network_security_group`, `route_table`, `virtual_network_peering`, `private_dns_zone`, `private_endpoint`)
  and the `integration_network` composite: a spoke VNet with subnets from one map, one NSG per subnet, an
  optional `0.0.0.0/0` route to a hub firewall, `privatelink.*` DNS zones and hub peering.
- `integration_landing_zone`: `private_endpoint` (Key Vault and Service Bus), `service_bus_network_rule_set` and
  `service_bus_public_network_access_enabled`. `service_bus_messaging` and `service_bus` take `network_rule_set`.
- `function_app_stack`: `private_endpoint` (app, storage blob/queue/table, dedicated Key Vault),
  `storage_network_rules`, `storage_public_network_access`, `public_network_access_enabled`, and
  `dedicated_key_vault.network_acls`. All new inputs default to the old behaviour.
- `naming`: `shared.virtual_network`.
- Example: `network_mode` = `public` (default), `service_endpoints` or `private_endpoints`, all three planned in
  the mocked test. The provider sets `storage.data_plane_available = false` and registers `Microsoft.Network`.
- Pipelines: `terraform-deploy.yml` takes `tf_vars` (non-secret Terraform variables for one run); `deploy-example`
  has a `network_mode` choice.
- CI and `scripts/validate.sh` run `terraform test` in every folder that has tests, not only examples.
- Docs: [docs/networking.md](docs/networking.md) with both options, two draw.io diagrams and the rules behind them.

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
