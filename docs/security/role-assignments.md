# Role assignments by the pipelines

The pipelines create role assignments themselves, so nobody has to click them together in the portal:
each Function App's managed identity gets exactly the data roles it needs, on exactly the resource it uses.
This page describes which roles the pipeline identity holds, what limits it, and the risks that remain.
Everything here follows the Microsoft documentation linked in each section.

![Role assignment by the pipelines](../diagrams/role-assignment-by-pipelines.png)

## Condition on role assignment

The pipeline identity assigns roles through constrained delegation, as described in
[Delegate Azure access management to others](https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-overview).
The condition is the Microsoft example
[Constrain roles and principal types](https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-principal-types),
built from the [role catalogue](../../terraform/modules/basic/role_catalogue/roles.json) by
[`scripts/setup/delegate-role-assignments.sh`](../../scripts/setup/delegate-role-assignments.sh).

| From the Microsoft documentation | In this repository |
| --- | --- |
| Delegate with *Role Based Access Control Administrator*, not *Owner* or *User Access Administrator* | Met. Assigned on the identity's own subscription, the script fails if the identity also holds Owner, User Access Administrator or an unconditioned RBAC Administrator. |
| Constrain the roles that can be assigned | Met. The 8 data-plane roles of the catalogue ([appendix](#appendix-role-catalogue)), none of which can assign roles or manage resources. |
| Constrain the principal types | Met. `Group` and `ServicePrincipal`, never `User`. |
| Constrain which role assignments can be removed | Met. Only assignments of the same 8 roles, for the same principal types (so `terraform destroy` works and nothing else can be removed). |
| Constrain the principals (Microsoft example [Constrain roles and specific groups](https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples#example-constrain-roles-and-specific-groups)) | Met for the identity itself: it cannot add or remove assignments for its own object ID (`PrincipalId` with `ForAnyOfAllValues:GuidNotEquals`, a [request attribute on write and a resource attribute on delete](https://learn.microsoft.com/en-us/azure/role-based-access-control/conditions-authorization-actions-attributes#principal-id)). The only exception is a role marked `self_assignable` in the catalogue: *Key Vault Secrets Officer*, which Terraform gives the deployer on the vaults it creates so it can write their secrets. Without this, the identity could give itself *Storage Blob Data Owner* on the state account and read every environment's state. |

The condition can only be changed by someone with *Owner* or *User Access Administrator* on the
subscription. The identity cannot change it.

Prove it from the identity itself with
[`pipelines/azure-devops/rbac-condition-check.yml`](../../pipelines/azure-devops/rbac-condition-check.yml):
it tries to give itself *Reader*, *User Access Administrator*, *Storage Blob Data Owner* and *Key Vault Secrets
User*, and a catalogue role to a user (all five must be refused). It gives itself *Key Vault Secrets Officer* (the
one `self_assignable` role) and a catalogue role to a made-up service principal: both must be allowed and are
removed again by their ID. It leaves nothing behind.

To add a role: add it to `roles.json` in a pull request, run the script again with an Owner account, then use
the role in a module. The order matters: Azure refuses a role that is not in the condition.

## In the Terraform modules

The modules stay inside the same limits, and fail at `terraform plan` instead of at apply time.

| | In the modules |
| --- | --- |
| Roles | Every role comes from the [role catalogue](../../terraform/modules/basic/role_catalogue). Roles a caller chooses ([`iam`](../../terraform/modules/basic/iam), `extra_storage_roles`, declared [`connections`](../../terraform/modules/basic/connections)) are checked by a precondition at plan time; the fixed ones by [`scripts/check-role-catalogue.sh`](../../scripts/check-role-catalogue.sh) in CI. |
| Principal types | Every assignment sets `principal_type`: `ServicePrincipal` for managed identities and the deployer, `Group` for people (`secret_principal_type` in the Key Vault module). `User` is refused. |
| Scope | One resource per assignment: the topic for *Data Sender*, the subscription for *Data Receiver*, the app's own storage account and vault. Namespace-wide roles only when a caller asks for them. |
| Key Vault | The [Azure RBAC permission model](https://learn.microsoft.com/en-us/azure/key-vault/general/rbac-guide) (Azure's default for new vaults) is the default in the `key_vault` module and always on in the composite modules. Access policies cannot be limited by the condition. |
| Application | An application can get its own vault (`dedicated_key_vault`), and its system-assigned managed identity gets *Key Vault Secrets User* on it. |
| Teams | Which team group gets *Key Vault Secrets Officer* is one input per vault (`key_vault_administrators`, `dedicated_key_vault.secret_officers`), set per environment in the `tfvars`. |
| Stages | `prd` deploys only from `main`: the [reusable workflow](../../.github/workflows/terraform-deploy.yml) (`main_only_environments`) and the [Azure DevOps stages](../../pipelines/azure-devops/templates/stages.yml) (`MainOnlyStages`) stop any other branch. |
| Changes | `main` takes changes only through pull requests with green CI (fmt, validate, mocked tests, role catalogue check). |

## Pipeline and identity

| | In this repository |
| --- | --- |
| Sign-in | [Workload identity federation](https://learn.microsoft.com/en-us/entra/workload-id/workload-identity-federation) (OIDC) from GitHub Actions and Azure DevOps. The app registration has no secret and no certificate. |
| Scope | One identity per environment. Put each environment in its own subscription where you can ([subscription recommendations](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-subscriptions)): the identity then has no rights in another environment. |
| Roles | *Contributor* on its own subscription (Terraform creates the resource groups), *Storage Blob Data Contributor* on the state container only, *Role Based Access Control Administrator* with the condition above. No Microsoft Graph permissions. |
| Resource locks | None. Creating or deleting a lock needs `Microsoft.Authorization/locks/*` ([who can create or delete locks](https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/lock-resources#who-can-create-or-delete-locks)), which *Contributor* excludes and *RBAC Administrator* does not grant. The subscription owner locks the `acc`/`prd` resource groups with [`scripts/setup/lock-resource-groups.sh`](../../scripts/setup/lock-resource-groups.sh) (`.ps1`) after the first apply; the modules no longer create locks by default. |
| Checks | GitHub: environment `<env>` with required reviewers and `main` only; `<env>-plan` without reviewers. Azure DevOps: approval on the environment; add a branch control check (`refs/heads/main`) on the `prd` service connection. |
| Code | `main` needs a pull request; the pipeline definitions live in the same repository. |
| Logging | Every role assignment is written to the subscription's [Activity log](https://learn.microsoft.com/en-us/azure/azure-monitor/platform/activity-log) (90 days). Export it to Log Analytics with a diagnostic setting on the subscription to keep it longer and alert on it. |

## Risks

| Risk | Level | Why |
| --- | --- | --- |
| Self-assignment | 🟢 Low | Refused by the condition, except *Key Vault Secrets Officer* (`self_assignable`), which Terraform needs on the vaults it writes secrets to. It still reaches any vault in the condition's scope: assign the RBAC Administrator role on the environment's resource groups instead of the subscription to limit that. |
| Privilege escalation | 🟢 Low | No catalogue role can assign roles, and the identity cannot change its own condition. |
| Access for people outside a group | 🟢 Low | `User` is not an allowed principal type: people get access through groups, which are reviewed in Entra ID. |
| Misuse of keys or certificates | 🟢 Low | No catalogue role allows a Key Vault key or certificate operation; *Secrets Officer* covers secrets only. |
| Crossing environments | 🟢 Low | One identity per environment; with a subscription per environment it cannot touch another one. |
| Blast radius | 🟡 Limited | One environment: *Contributor* on its resource groups (on the subscription only without the vending pipeline), plus the 8 data roles for groups and service principals. |

Done since: `plan` has its own identity with the custom *Terraform Plan Reader* role, and *Contributor* sits on
pre-created resource groups only (the vending pipeline makes them). See [pipeline identities](pipeline-identities.md).
The plan identity still writes the plan file next to the state (`plans/` in the state container), so it keeps
*Storage Blob Data Contributor* on that container.

## Appendix: role catalogue

| Role | Used for |
| --- | --- |
| Azure Service Bus Data Receiver | an application reads its own Service Bus subscription |
| Azure Service Bus Data Sender | an application sends to one topic |
| EventGrid Data Sender | an application publishes events to one Event Grid topic |
| Key Vault Secrets Officer | the deployer and the team group write secrets in a vault |
| Key Vault Secrets User | an application reads secrets from its vault |
| Monitoring Metrics Publisher | the workload identity sends metrics |
| Storage Blob Data Contributor | an application reads and writes blobs in one container |
| Storage Blob Data Owner | the Functions host on its own storage account ([required by the host](https://learn.microsoft.com/en-us/azure/azure-functions/manage-connections?pivots=functions-auth-identity#grant-permissions-to-an-identity)) |
| Storage Queue Data Contributor | the Functions host on its own storage account |
| Storage Queue Data Message Sender | an application or an Event Grid topic puts messages on one queue |
| Storage Table Data Contributor | the Functions host (diagnostic events) and an application's own tables |

## Declared connections

![Declared connections: exact data roles](../diagrams/declared-connections.png)

Most role assignments say the same thing: this identity may do that with this resource. The
[connections module](../../terraform/modules/basic/connections) takes exactly that (`from`, `to`, `kind`, `can`) and
looks the roles up in the catalogue (`connections` in `roles.json`). Adding a component to a platform then means
declaring its connections; the roles come with them, and with key access switched off on the target there is no
other way in. See [security first](security-first.md).

## Microsoft documentation

- [Best practices for Azure RBAC](https://learn.microsoft.com/en-us/azure/role-based-access-control/best-practices)
- [Delegate Azure access management to others](https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-overview)
- [Examples to delegate role assignment management with conditions](https://learn.microsoft.com/en-us/azure/role-based-access-control/delegate-role-assignments-examples)
- [Well-Architected Framework: identity and access management](https://learn.microsoft.com/en-us/azure/well-architected/security/identity-access)
- [Azure RBAC for Key Vault](https://learn.microsoft.com/en-us/azure/key-vault/general/rbac-guide)
