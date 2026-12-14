# Pipeline identities: vending, plan and deploy

Every pipeline identity gets the smallest role on the smallest scope it needs. Instead of one deployment
identity with *Contributor* on the whole subscription, there are three identities per environment:

| Identity | Pipeline | Roles | Scope |
| --- | --- | --- | --- |
| **vending** (`sc-azure-iac-vending-<env>`) | `pipelines/azure-devops/resource-groups.yml` | custom *Resource Group Vendor* (create resource groups, set locks, no delete) + *RBAC Administrator* with a condition: only the `vending_roles` (Contributor, Reader, Terraform Plan Reader), only to the listed identities and groups, never to itself; *Storage Blob Data Contributor* on the state container | subscription (state: container) |
| **plan** (`sc-azure-iac-<env>-plan`) | Plan stage of `deploy-example.yml` | custom *Terraform Plan Reader* (Reader + `Microsoft.Web/sites/config/list/action`) + *Storage Blob Data Contributor* on the state container (it writes the saved plan there) | the project's resource groups |
| **deploy** (`sc-azure-iac-<env>`) | Deploy stage, after the environment approval | *Contributor* + *RBAC Administrator* with the role catalogue condition | the project's resource groups (no longer the subscription) |
| **developers** (Entra group per project) | none (people) | *Contributor* in dev and tst, *Reader* in acc and prd (`developer_roles`) | the project's resource groups |

The deploy identity can no longer create resource groups, so a mistake or a compromised pipeline cannot spread
outside the groups a project was given. Developers keep full access where they work (dev, tst) without any
manual step: a new project or environment is a pull request to `platform/projects.yaml`.

## How it fits together

![Pipeline identities: vending, plan, deploy](../diagrams/pipeline-identities.png)

1. A pull request adds a project to [`platform/projects.yaml`](../../platform/projects.yaml) (owner, cost center,
   developer group key, applications, environments). No IDs go into the repository.
2. After merge to `main`, the vending pipeline runs `terraform/platform/resource_groups` per environment:
   - creates `rg-<workload>-<env>-<region>` and `rg-<workload>-<application>-<env>-<region>` (and the shared
     `rg-shared-<env>-<region>`) with the **naming module**, tags `environment`, `project`, `owner`,
     `cost_center`, `managed_by`;
   - adds a *CanNotDelete* lock in `acc` and `prd` (`locked_environments`);
   - assigns Contributor to the deploy identity, Terraform Plan Reader to the plan identity and the developer role to the
     project's group, on each resource group.
3. The deployment (`terraform/examples/integration_platform` with `create_resource_groups = false`, the default)
   derives the same names from the same naming module and deploys into the existing groups.

Names are identical in Terraform and Bicep: [`bicep/modules/basic/naming`](../../bicep/modules/basic/naming/README.md)
mirrors [`terraform/modules/basic/naming`](../../terraform/modules/basic/naming/README.md), and
`scripts/check-naming-parity.sh` fails the build if they ever differ.

## Guardrails on the vending pipeline itself

The vending identity is powerful (it hands out Contributor), so it is fenced in several ways:

| Guardrail | Where |
| --- | --- |
| Cannot delete resource groups (no `resourceGroups/delete` in the custom role) | `scripts/setup/delegate-resource-group-vending.sh` |
| Can assign only Contributor, Reader and Terraform Plan Reader (`vending_roles` in the role catalogue), only to Group or ServicePrincipal | condition on RBAC Administrator |
| Can assign only to the principals in `ALLOWED_PRINCIPAL_IDS`, never to itself | condition on RBAC Administrator |
| Terraform refuses any other role before it reaches Azure | precondition in `terraform/platform/resource_groups/main.tf`, `scripts/check-role-catalogue.sh` |
| Runs only from `main`, no pull request trigger, environment approval | `pipelines/azure-devops/resource-groups.yml` (`MainOnlyStages`) |
| Who may change the projects file | branch policy + CODEOWNERS on `platform/` |

## Migrating from Contributor on the subscription

1. Create the plan and vending app registrations and service connections the same way as the deploy one
   ([docs/setup](../setup/README.md), section 2), with no secrets.
2. Run `scripts/setup/delegate-resource-group-vending.sh` (or `.ps1`) as Owner with the vending identity's
   object ID, `ALLOWED_PRINCIPAL_IDS` = deploy, plan and developer group IDs, and `STATE_SCOPE` = the `tfstate`
   container (the vending pipeline keeps its own state there and gets *Storage Blob Data Contributor* on it only).
3. Fill the variable group `resource-groups` (`deployment_principal_id`, `plan_principal_id`,
   `developer_groups` as JSON) and run `resource-groups.yml` for `dev`.
4. Run `deploy-example.yml` with `SeparatePlanIdentity = true` and check that plan and apply pass.
5. Remove *Contributor* on the subscription from the deploy identity and move its *RBAC Administrator*
   assignment from the subscription to the resource groups (re-run `delegate-role-assignments.sh` with
   `SCOPE=<resource group id>` per group).

## Known limits

- **Plan needs more than Reader** (live test 2026-12-14): once Function Apps exist, `terraform plan`
  refreshes their app settings and Reader gets `403 AuthorizationFailed` on
  `Microsoft.Web/sites/config/list/action`. Everything else refreshes with Reader (no `listKeys`: shared keys
  are off). So the plan identity gets the custom *Terraform Plan Reader* (Reader + `sites/config/list` and
  `sites/slots/config/list`), never Contributor. That action returns setting values, so app settings must
  hold no secrets: Key Vault references and identity-based connections only.
- **Locks in acc and prd** block deletes inside the group, the deploy identity's role assignments included.
  A destroy or replace there needs the lock removed first by an Owner (same as `lock-resource-groups.ps1`).
- **Deleting a project** is a manual Owner step on purpose: remove it from the file, then delete its groups.

## Tests

| Test | What it proves |
| --- | --- |
| `terraform/platform/resource_groups/tests/plan.tftest.hcl` | names and tags per environment, locks only in acc and prd, Contributor/Terraform Plan Reader/developer assignments per group, a role outside `vending_roles` fails |
| `terraform/examples/integration_platform/tests/plan.tftest.hcl` (`plan_dev`) | the deployment creates no resource groups by default and uses the same names |
| `scripts/check-naming-parity.sh` | Terraform and Bicep naming return the same names |
| `scripts/check-role-catalogue.sh` | the vending roles are in the catalogue and nothing else is assigned |

## Microsoft docs

- [Delegate Azure role assignment management with conditions](https://learn.microsoft.com/azure/role-based-access-control/delegate-role-assignments-overview)
- [Examples: constrain roles and specific groups or users](https://learn.microsoft.com/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-specific-groups-or-users)
- [Azure custom roles](https://learn.microsoft.com/azure/role-based-access-control/custom-roles)
- [Subscription vending](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/design-area/subscription-vending) (same idea one level lower)
- [Lock resources](https://learn.microsoft.com/azure/azure-resource-manager/management/lock-resources)
- [Define your naming convention](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming)
