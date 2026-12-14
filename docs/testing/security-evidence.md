# Security evidence: live run of 2026-12-14

Every claim in [security first](../security/security-first.md) tried on a real Azure subscription through the
Azure DevOps pipelines of this repository, in `dev`, West Europe. Each row is an attempt to break the rule, with the
result Azure gave. Subscription, tenant and object IDs are blurred; nothing else is edited.

Run list with all live tests: [live-tests.md](live-tests.md).

## Summary

| # | Rule | How it was tried | Result |
| --- | --- | --- | --- |
| 1 | No Service Bus keys | Took the namespace SAS key and sent a message with it | ✅ HTTP 401, logged as "sas authentication has been disabled" |
| 2 | No storage account keys | Listed containers with the account key, both accounts | ✅ `KeyBasedAuthenticationNotPermitted` |
| 3 | Key Vaults closed | Read the vault settings | ✅ RBAC permission model, network default action Deny |
| 4 | Exact data roles per app | Listed every role of both app identities | ✅ Publisher: Data Sender on its topic. Subscriber: Data Receiver on its subscription. Nothing on the subscription |
| 5 | It still works | 100 orders through the publisher, Service Bus and the subscriber | ✅ 100 of 100 processed, 0 dead letters, p95 1.57 s |
| 6 | Deploy identity has nothing on the subscription | Deployed the full example into vended resource groups | ✅ 37 resources applied, apps deployed, 120 more orders, 0 dead letters |
| 7 | Deploy identity cannot widen its rights | `rbac-condition-check` on a vended group: 5 forbidden grants, 2 allowed | ✅ 7 of 7 as expected |
| 8 | Plan identity only reads | Second plan with plain Reader, then with *Terraform Plan Reader* | ✅ Reader: 403 on Function App settings. Terraform Plan Reader: 37 refreshed, no changes |
| 9 | Pipeline identities have no secrets | Checked the app registrations | ✅ 0 client secrets, 0 certificates, 1 federated credential each |
| 10 | Vending only from `main`, with approval | Environment checks on `resource-groups-dev` | ✅ Branch control `refs/heads/main` + approval |
| 11 | API needs a valid token | No token, a token for another audience, a garbage token | ✅ 401 for all three |
| 12 | API checks the role per operation | A token with only `Orders.Read` | ✅ GET 200, POST 403 |
| 13 | Only assigned callers get a token | Service principal of the API | ✅ `appRoleAssignmentRequired = true`, the reader group is the only assignment |

Not tried live yet: API Management gateway logs in Log Analytics and the Azure Policy layer (both next release), and the refusals
run as the vending and deploy identities themselves (creating or deleting a resource group, granting Owner).

## 1. No keys anywhere

Service Bus: local (SAS) authentication is off. The key still exists on the namespace, Azure refuses it.

![Service Bus local authentication disabled](evidence/01-servicebus-local-auth-disabled.png)

![SAS key refused with HTTP 401](evidence/30-servicebus-sas-key-refused.png)

Storage: Shared Key is off on both Function App host accounts, Microsoft Entra authorization is the default.

![Storage account key access disabled](evidence/02-storage-shared-key-disabled.png)

![Account key refused](evidence/31-storage-shared-key-refused.png)

Key Vault: RBAC only (no access policies), public access only from selected networks, none selected.

![Key Vault RBAC permission model](evidence/04-keyvault-rbac-only.png)

![Key Vault network default deny](evidence/03-keyvault-network-deny.png)

## 2. Exact data roles

The `connections` module gives each component one data role on the narrowest resource. On the `orders` topic the
only direct assignment is the publisher's Data Sender:

![Only the publisher has a role on the topic](evidence/05-topic-orders-only-data-sender.png)

![Roles of both app identities](evidence/32-app-identities-exact-roles.png)

And it still works: 100 orders end to end, nothing dead-lettered.

![Load test 100 of 100](evidence/33-load-test-100-orders.png)

![Subscription with 0 dead letters](evidence/06-subscription-0-dead-letters.png)

## 3. Pipelines: vending, deploy and plan identities

The vending pipeline creates the resource groups and gives each pipeline identity a role on those groups only:
Contributor for deploy, *Terraform Plan Reader* for plan, Contributor for the developer group. The deploy identity also
holds *Role Based Access Control Administrator* with a condition (the catalogue roles, groups and service principals
only, never itself).

![Role assignments on a vended resource group](evidence/10-vended-group-roles.png)

The condition, tried as the deploy identity on that group:

![rbac-condition-check 7 of 7](evidence/34-rbac-condition-check-7-of-7.png)

Plain Reader is not enough for `terraform plan` once Function Apps exist: the azurerm provider reads their app
settings, which is a `list` action.

![Plan with Reader fails with 403](evidence/12-plan-with-reader-403.png)

So the plan identity gets a custom role: Reader plus that one action, nothing else.

![Terraform Plan Reader role](evidence/11-terraform-plan-reader-role.png)

![Plan with Terraform Plan Reader passes](evidence/13-plan-with-terraform-plan-reader-ok.png)

No pipeline identity has a secret: each one signs in with workload identity federation.

![Vending identity: federated credential only](evidence/14-vending-identity-federated-no-secret.png)

The vending identity itself can only grant the roles the vending needs, to groups and service principals:

![Vending identity's RBAC condition](evidence/15-vending-rbac-condition.png)

The vending environment runs only from `main` and needs an approval:

![Environment checks](evidence/16-ado-environment-checks.png)

## 4. APIs with OAuth 2.0 and app roles

The `orders` API in API Management (Developer tier) gets an app registration with two app roles, and only callers
assigned a role get a token.

![Orders API app roles](evidence/20-api-app-roles.png)

API Management validates the token (issuer, audience, roles) before anything else and drops any subscription key:

![validate-azure-ad-token policy](evidence/21-apim-validate-azure-ad-token.png)

![API tests](evidence/35-apim-oauth-app-roles.png)

## How to run it yourself

- Deploy and the load test: [docs/setup](../setup/README.md), `tools/loadtest/servicebus-load.sh`
- Condition check: `pipelines/azure-devops/rbac-condition-check.yml`
- Vending: `pipelines/azure-devops/resource-groups.yml` after `scripts/setup/delegate-resource-group-vending.sh`

Microsoft docs used: [Service Bus local auth](https://learn.microsoft.com/azure/service-bus-messaging/disable-local-authentication),
[prevent Shared Key](https://learn.microsoft.com/azure/storage/common/shared-key-authorization-prevent),
[Key Vault RBAC](https://learn.microsoft.com/azure/key-vault/general/rbac-guide),
[delegate role assignments with conditions](https://learn.microsoft.com/azure/role-based-access-control/delegate-role-assignments-overview),
[workload identity federation in Azure DevOps](https://learn.microsoft.com/azure/devops/pipelines/library/connect-to-azure),
[validate-azure-ad-token](https://learn.microsoft.com/azure/api-management/validate-azure-ad-token-policy).
