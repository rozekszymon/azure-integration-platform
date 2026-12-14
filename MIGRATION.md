# Migration

## Security first (December 2026)

Breaking: secure defaults, no keys in outputs, write-only secrets. The full list is in
[docs/security/security-first.md](docs/security/security-first.md#defaults-that-changed). What to do:

- **Service Bus SAS.** `local_auth_enabled` is now `false`. Move every client to its managed identity with Azure
  Service Bus Data Sender or Data Receiver on its entity (`function_app_stack` already does), or set it back to
  `true` with a written reason. The `authorization_rule` input and the key/connection string outputs are gone.
- **Key and connection string outputs.** Removed from `service_bus`, `service_bus_messaging`,
  `storage_account_public` (connection string), `log_analytics_workspace`, `application_insights` and `monitoring`.
  Use the endpoints and a data role instead.
- **`storage_blob`.** No SAS URL and no `storage_connection_string` input any more: give readers a data role.
- **`key_vault`.** Existing vaults: set `purge_protection_enabled = false` and `soft_delete_retention_days = 7` if that
  is what they have (retention cannot change after creation, purge protection cannot be turned off). Set
  `add_current_principal_as_administrator = true` only where Terraform writes secrets. The firewall now denies by
  default: pass `network_acls = { default_action = "Allow" }` to keep a vault open (not recommended).
- **`integration_landing_zone`.** `create_workload_identity` is `false` and the identity gets no roles; declare its
  connections with `basic/connections`. `deployer_writes_secrets = true` gives the deployer Secrets Officer again.
- **`function_app_stack`.** `service_bus.namespace_roles` is gone (declare a connection on the entity).
  `key_vault_secrets` (map) is replaced by `key_vault_secret_names` (list) and the ephemeral
  `key_vault_secret_values`; it needs Terraform >= 1.11 and writes with `value_wo`, so the next apply rewrites
  existing secrets once and drops their values from the state.
- **`key_vault_secrets_put_once`.** `secrets` holds names and metadata only, the values go into the ephemeral
  `secret_values`; the `secrets` output is gone.
- **`key_vault_secret`.** Returns only the reference (`versionless_id`, `app_setting_reference`), never the value.


### Resource groups from the vending pipeline

- `workload_base` gained `create_resource_group` (default `true`, a `moved` block keeps state). The example's new
  `create_resource_groups` defaults to **`false`**: the deployment expects `rg-shared-<env>-<region>`,
  `rg-<workload>-<env>-<region>` and `rg-<workload>-<application>-<env>-<region>` to exist. Either run the
  vending pipeline (`terraform/platform/resource_groups`) first, or set `create_resource_groups = true` for the
  old behaviour. Resource groups already in state: `terraform state rm` them in the deployment and `terraform import`
  them in the vending root, so nothing is recreated.
- `deploy-example.yml` uses a separate plan service connection (`sc-azure-iac-<env>-plan`, Reader) when
  `SeparatePlanIdentity` is true (default). Create it or set the parameter to false.
- The Deploy stage now also refuses `prd` from any branch other than `main`.


### API Management: OAuth 2.0 with app roles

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

## azurerm 3.x to 5.x

The modules now target **azurerm 5.x**, **azuread 3.x**, **azapi 2.x** and **Terraform >= 1.9**.
Most callers only need the provider upgrade; the module-specific input changes are listed below.

### For every root module

1. Remove any reliance on providers or backends configured *inside* these modules. They used to declare
   `provider "azurerm"` and `backend "azurerm" {}`; that made `count`/`for_each`/`depends_on` on the modules
   impossible. Configure providers and the backend in your root module.
2. Upgrade the providers:
   ```hcl
   azurerm = { source = "hashicorp/azurerm", version = "~> 5.16" }
   azuread = { source = "hashicorp/azuread", version = "~> 3.10" } # API Management modules
   azapi   = { source = "Azure/azapi",       version = "~> 2.14" } # logic_app_trigger_http_request_data
   ```
3. azurerm 4.0+ requires `subscription_id` in the provider block (or `ARM_SUBSCRIPTION_ID`).
4. azurerm 5.0 no longer registers Resource Providers. Use `resource_providers_to_register = [...]`
   or `resource_provider_registrations = "legacy"` to keep the old behaviour.
5. Run `terraform init -upgrade` and `terraform plan`. Expect in-place updates (new secure defaults and tags),
   not replacements. Review anything that says *must be replaced*.

### Breaking input/output changes per module

| Module | Change |
| ------ | ------ |
| all with diagnostics | `retention_policy` and `metric` blocks were removed by azurerm; now `enabled_metric`. New `diagnostics_enabled` input: set it to `true` when the Log Analytics workspace is created in the same apply. |
| `application_insights` | `log_analytics_workspace_id` is now **required** (classic Application Insights is retired). |
| `storage_container` | `storage_account_name` replaced by **`storage_account_id`**. New outputs `id`, `url`. |
| `storage_blob` | `storage_account_name` + `storage_container_name` replaced by **`storage_container_id`**. New outputs `id`, `url`. |
| `storage_account_public` | `nfsv3_enabled` no longer looks up your public IP via `checkip.amazonaws.com`; pass `network_rules` instead. `static_website` now creates a separate `azurerm_storage_account_static_website` resource. Diagnostic settings moved to one `for_each` resource (handled by `moved` blocks). Fixed: file diagnostics were keyed on the `table` setting. |
| `key_vault` | Uses `rbac_authorization_enabled`. **Fixed inverted logic**: `add_current_principal_as_administrator = true` now really adds the Terraform identity (it used to do the opposite). `secret_readers` now get `Get, List` only (they used to get full secret permissions). With `enable_rbac = true` the lists become Key Vault Secrets Officer/User role assignments. |
| `key_vault_secret` | `variables.tf` contained an output instead of the variables; the module works now (`secret_name`, `key_vault_id`). |
| `key_vault_secrets_put_once` | `for_each` keys are secret names only, so secret values no longer leak into plans. |
| `service_bus_topic` / `service_bus_subscription` | Inputs unchanged, mapped to the renamed `*_enabled` provider arguments. |
| `function_app_linux` | `use_32_bit_worker` now defaults to `false`; `https_only` to `true`; FTP/WebDeploy basic auth is off; `dotnet_isolated` is a `bool`. New `application_stack`, `application_insights_connection_string`, `storage_uses_managed_identity`, `tags`. New output `id`. |
| `logic_app` | `templates_files` is now optional (both null = empty workflow). `null_resource` replaced by `terraform_data` (moved automatically). `log_retention_days` is unused. |
| `logic_app_trigger_http_request_data` | azapi 2.x; `trigger_endpoint` and `trigger_signature` are now **sensitive** (they contain the SAS signature). |
| `api_management` | Global policy is a separate `azurerm_api_management_policy` resource. Logger accepts `connection_string`. azuread 3.x attribute names. |
| `api_management_api` | `soap_pass_through` maps to `api_type = "soap"`; `subscription_required` and `soap_pass_through` are `bool`. Diagnostics no longer fail when `api_diagnostic_settings = null`. |
| `iam` | Optional `role_definition_id`, `description`, `condition`. |

### New modules

* `naming`, `service_bus_queue`, `api_management_subscription`
* `composite/monitoring`, `composite/service_bus_messaging`, `composite/workload_base`,
  `composite/function_app_stack`, `composite/integration_landing_zone`
