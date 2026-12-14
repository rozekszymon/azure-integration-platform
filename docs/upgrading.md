# Upgrading

Breaking changes per release and what to do about them. The release notes are in
[CHANGELOG.md](../CHANGELOG.md).

## Security first (v0.3.0, December 2026)

The example uses managed identities and write-only Key Vault inputs. The full list is in
[docs/security/security-first.md](security/security-first.md#defaults-that-changed). What to do:

- Migrate vault access policies to equivalent RBAC grants and verify access before upgrading. The vault module rejects `enable_rbac = false`. Only `dev` and `tst` may disable purge protection in the integration example.
- Supply full Service Bus entity IDs matching the declared connection kind. Replace empty operation role lists with explicit API roles.
- Replace inline encrypted APIM named values with versionless Key Vault references. Review old plans and state for credentials and rotate any that were exposed.
- The optional APIM subscription module requires Terraform 1.11 or later. When copying a key to Key Vault, set `key_vault_secret.version = 1` and increment it on each rotation or replacement. The APIM resource can still retain the key in state.
- **Service Bus SAS.** `local_auth_enabled` is now `false`. Move every client to its managed identity with Azure
  Service Bus Data Sender or Data Receiver on its entity (`function_app_stack` already does), or set it back to
  `true` with a written reason. The `authorization_rule` input and the key/connection string outputs are gone.
- **Key and connection string outputs.** Removed from `service_bus`, `service_bus_messaging`,
  `storage_account_public` (connection string), `log_analytics_workspace`. Application Insights connection strings and the optional storage key output remain available.
  Use the endpoints and a data role instead.
- **`storage_blob`.** No SAS URL and no `storage_connection_string` input any more: give readers a data role.
- **`key_vault`.** Existing vaults: set `purge_protection_enabled = false` and `soft_delete_retention_days = 7` if that
  is what they have (retention cannot change after creation, purge protection cannot be turned off). Set
  `add_current_principal_as_administrator = true` only where Terraform writes secrets. The firewall now denies by
  default and rejects `default_action = "Allow"`. Configure specific IPs, subnets or private endpoints before upgrading.
  Set `bypass = "None"` if trusted services do not need an exception. See [Microsoft Key Vault guidance](https://learn.microsoft.com/azure/key-vault/general/secure-key-vault).
- **`integration_landing_zone`.** `create_workload_identity` is `false` and the identity gets no roles; declare its
  connections with `basic/connections`. `deployer_writes_secrets = true` gives the deployer Secrets Officer again.
- **`function_app_stack`.** `service_bus.namespace_roles` is gone (declare a connection on the entity).
  `key_vault_secrets` (map) is replaced by `key_vault_secret_names` (list) and the ephemeral
  `key_vault_secret_values`; it needs Terraform >= 1.11 and writes with `value_wo`, so the next apply rewrites
  existing secrets once and drops their values from the state.
- **`key_vault_secrets_put_once`.** `secrets` holds names and metadata only, the values go into the ephemeral
  `secret_values`; the `secrets` output is gone.
- **`key_vault_secret`.** Returns only the reference (`versionless_id`, `app_setting_reference`), never the value.


## Resource groups from the vending pipeline

- `workload_base` gained `create_resource_group` (default `true`, a `moved` block keeps state). The example's new
  `create_resource_groups` defaults to **`false`**: the deployment expects `rg-shared-<env>-<region>`,
  `rg-<workload>-<env>-<region>` and `rg-<workload>-<application>-<env>-<region>` to exist. Either run the
  vending pipeline (`terraform/platform/resource_groups`) first, or set `create_resource_groups = true` for the
  old behaviour. Resource groups already in state: `terraform state rm` them in the deployment and `terraform import`
  them in the vending root, so nothing is recreated.
- `deploy-example.yml` uses a separate plan service connection (`sc-azure-iac-<env>-plan`, *Terraform Plan Reader*) when
  `SeparatePlanIdentity` is true (default). Create it or set the parameter to false.
- The Deploy stage now also refuses `prd` from any branch other than `main`.


## API Management: OAuth 2.0 with app roles

- `api_management_api`: new required `tenant_id` and `app_roles`; `callers` replaces `group_id`. Removed: the
  OAuth authorization server with its client secret (`authorization_tenant`, `auth_endpoint`, `token_endpoint`,
  `client_registration_endpoint`, `developer_portal_url`), `aad_settings` (the policy uses
  `validate-azure-ad-token` with `tenant_id`), the `Default.OAuth` scope and `Default.Access` role (output
  `default_role` is gone, use `app_role_ids`). `backend_type` defaults to `managed-identity`. Backend secrets are
  named values: `basic_auth_settings.{username,password}_named_value`, `body_auth_settings.*_named_value`,
  `oauth_settings.client_secret_named_value`, `api_token_settings.token_named_value`; Key Vault data sources and
  literal passwords are removed. `subscription_required` defaults to false (the product follows it).
- `api_management_api_operation`: new required `required_roles` (`[]` on purpose for "any role of the API").
- `api_management`: no app registration, no secret and no Graph application permissions by default;
  `developer_portal_sign_in` + `developer_portal_client_secret` to turn portal sign-in on. Output
  `app_registration_secret` removed. Logger: `connection_string` required, `instrumentation_key` removed,
  `identity_client_id` defaults to `SystemAssigned` (Monitoring Metrics Publisher is assigned on the Application
  Insights resource). `min_api_version = "2021-08-01"`. Diagnostics verbosity default `information`.
- `api_management_subscription`: `product_name` is required, output `primary_key` removed.
