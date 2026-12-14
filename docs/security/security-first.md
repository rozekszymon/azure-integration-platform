# Security first

Every access between people, applications, pipelines and Azure resources goes through Entra ID and gets exactly the
rights that one connection needs. There are no keys to fall back on and no "open for now": a missing role goes into
the [role catalogue](../../terraform/modules/basic/role_catalogue/roles.json), never into a workaround. The modules
make this the default, the tests check it, and the skills teach it.

## Rules

| Area | Rule | Where the repository applies it |
| --- | --- | --- |
| Identity | Applications and pipelines authenticate with managed identities and workload identity federation (OIDC). No account keys, connection strings with keys, SAS tokens or client secrets. | every module, `src/`, pipelines |
| Key paths off | Service Bus `local_auth_enabled = false`, Storage `shared_access_key_enabled = false` and Entra ID as the default, Key Vault in RBAC mode. | `service_bus`, `service_bus_messaging`, `integration_landing_zone`, `storage_account_public`, `key_vault` |
| Exact data roles | Each connection is declared (`from`, `to`, `kind`, `can`) and gets one data role on the narrowest resource: Data Sender on the topic it sends to, Data Receiver on its own subscription, never both, never namespace-wide. | [`connections`](../../terraform/modules/basic/connections), `function_app_stack` (`connections`) |
| No shared identity | Each application has its own identity. The landing zone's shared identity is off by default and gets no roles of its own. | `integration_landing_zone` (`create_workload_identity`) |
| Network | Key Vault denies by default (`network_acls` null means Deny); only our subnets, private endpoints or an agent IP for the time of a run get in. In `private_endpoints` mode the vaults and Service Bus have no public endpoint. | `key_vault`, example `network_mode` |
| Secrets | Prefer none. The few that remain are written with write-only arguments (`value_wo`) from ephemeral variables and never reach the plan file or the state. No module outputs a key or connection string. | `function_app_stack` (`key_vault_secret_names`), `key_vault_secrets_put_once`, `key_vault_secret` |
| Key Vault | Purge protection on and 90 days of retention by default (off only in test environments that are rebuilt with the same names), no ARM template reads, the deployer gets Secrets Officer only on a vault it writes to. | `key_vault`, `integration_landing_zone` (`deployer_writes_secrets`) |
| Pipelines | The smallest role on the smallest scope, the role catalogue in the RBAC Administrator condition, production only from `main`. | [role assignments](role-assignments.md), [pipeline identities](pipeline-identities.md) |
| APIs | OAuth 2.0: an app registration per API with app roles (`Orders.Read`, `Orders.Write`), assignment required, the role checked per operation in API Management and in the API. | [`api_management_api`](../../terraform/modules/basic/api_management_api) (`app_roles`, `callers`), [`api_management_api_operation`](../../terraform/modules/basic/api_management_api_operation) (`required_roles`), [`api_management`](../../terraform/modules/basic/api_management) |

## API access with OAuth 2.0

![API access with OAuth 2.0 app roles](../diagrams/apim-oauth-app-roles.png)

Every API we expose (through API Management or directly) has its own app registration with app roles named
`<Resource>.<Permission>`. The service principal has *assignment required*, so a caller without a role cannot get
a token. Callers get only the roles they need; API Management validates the token with `validate-azure-ad-token`
(401) and each operation checks its exact role (403). The backend validates the token again (defence in depth,
`[Authorize(Roles = "Orders.Write")]` in ASP.NET Core) and API Management reaches it with its managed identity.
No subscription keys for internal callers; a key is only for a third party that cannot do OAuth, scoped to one
product. The developer portal has no Entra sign-in (and no client secret) unless it is switched on.

## Defaults that changed

| Module | Setting | Before | Now |
| --- | --- | --- | --- |
| `service_bus`, `service_bus_messaging`, `integration_landing_zone` | `local_auth_enabled` | `true` | `false` |
| `service_bus` | `authorization_rule`, key and connection string outputs | available | removed |
| `storage_account_public` | `shared_access_key_enabled` / `default_to_oauth_authentication` | `true` / `false` | `false` / `true` |
| `storage_account_public`, `log_analytics_workspace`, `application_insights`, `monitoring` | connection string, workspace key, instrumentation key outputs | available | removed (the account key stays only for the Azure Files content share of Y1/EP plans) |
| `storage_blob` | SAS token from the account connection string | generated | removed: readers get a data role |
| `key_vault` | purge protection / retention / template deployment / deployer as Secrets Officer / firewall | off / 7 / on / on / open | on / 90 / off / off / Deny |
| `integration_landing_zone` | shared workload identity with Sender + Receiver on the namespace | on | off, no roles |
| `function_app_stack` | `namespace_roles`, `key_vault_secrets` | available | removed; `connections`, `key_vault_secret_names` + ephemeral `key_vault_secret_values` |
| example | `external_api_client_secret` (default `"change-me"`) | written to Key Vault | removed: no secrets in the example |

## Guardrails

CI and pipeline layers that stop regressions (Azure Policy follows in the next release): [guardrails.md](guardrails.md).

## Tested live and known limits

Tested on a real subscription on 2026-12-14 (Azure DevOps, `dev`): every check with a screenshot in [security evidence](../testing/security-evidence.md).
What is known and still open:

- The load test calls the publisher with a function key. Next: Easy Auth or API Management with a bearer token, so
  the last key in the sample goes away.
- `api_management_api` exposes app roles for applications only, no delegated scope, so a person cannot get a token
  with the Azure CLI to try an API by hand. Use a client application with the role.
- API Management gateway logs to Log Analytics and the Azure Policy layer ship in the next release, after their
  own live tests.
- Negative tests as the vending and deploy identities themselves (try a role outside the condition with their
  token) are covered by `rbac-condition-check` for the deploy identity only.

## Checked by tests

`terraform test` plans the example in every network mode with a mocked provider and fails when Service Bus local
auth is on, a vault is not Deny by default (or public in `private_endpoints` mode), the deployer holds a data role it
does not need, the shared identity exists, or an app gets more than its own subscription. The `connections` and
`function_app_stack` tests fail on an unknown kind or action, a `User` principal, or a secret written without
`value_wo`.

## Microsoft documentation

- [Disable local authentication in Service Bus](https://learn.microsoft.com/en-us/azure/service-bus-messaging/disable-local-authentication)
- [Prevent Shared Key authorization for a storage account](https://learn.microsoft.com/en-us/azure/storage/common/shared-key-authorization-prevent)
- [Azure Key Vault security best practices](https://learn.microsoft.com/en-us/azure/key-vault/general/best-practices)
- [Use identity-based connections in Azure Functions](https://learn.microsoft.com/en-us/azure/azure-functions/functions-identity-based-connections-tutorial-2)
- [Best practices for Azure RBAC](https://learn.microsoft.com/en-us/azure/role-based-access-control/best-practices)
- [Validate Microsoft Entra token policy in API Management](https://learn.microsoft.com/en-us/azure/api-management/validate-azure-ad-token-policy)
- [Write-only arguments in Terraform](https://developer.hashicorp.com/terraform/language/resources/ephemeral/write-only)
