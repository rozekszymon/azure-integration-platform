# API Management

Creates an API Management service with system identity, optional VNet, global policy, Application Insights logger
(Entra ID authentication with the service's identity by default) and diagnostics.

Security defaults: `min_api_version` blocks management API versions that return secrets in plain reads, no app
registration and no client secret unless `developer_portal_sign_in = true` (then only the delegated `User.Read`
permission, no `Directory.Read.All`, no implicit grant). APIs are protected with OAuth 2.0 app roles in
[`api_management_api`](../api_management_api).

## Usage

```hcl
module "api_management" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/api_management?ref=main"

  name                = "apim-integration-dev-weu"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"
  sku                 = "Developer_1"
  publisher_name      = "Contoso"
  publisher_email     = "api@contoso.com"

  api_management_logger_settings = {
    name                    = "appi-logger"
    application_insights_id = module.application_insights.id
    connection_string       = module.application_insights.connection_string
    identity_client_id      = "SystemAssigned" # default; the identity needs Monitoring Metrics Publisher
  }
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azuread | >= 3.0, < 4.0 |
| azurerm | >= 5.0, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azuread | >= 3.0, < 4.0 |
| azurerm | >= 5.0, < 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azuread_application.developer_portal](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/application) | resource |
| [azurerm_api_management.api_management](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management) | resource |
| [azurerm_api_management_diagnostic.apim_diagnostic](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_diagnostic) | resource |
| [azurerm_api_management_diagnostic.azure_monitor](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_diagnostic) | resource |
| [azurerm_api_management_identity_provider_aad.identity_provider_aad](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_identity_provider_aad) | resource |
| [azurerm_api_management_logger.apim_logger](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_logger) | resource |
| [azurerm_api_management_policy.global](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_policy) | resource |
| [azurerm_monitor_diagnostic_setting.diagnostic_setting](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_role_assignment.logger_telemetry](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azuread_client_config.current](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/data-sources/client_config) | data source |
| [azurerm_monitor_diagnostic_categories.diagnostic_categories](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | The name of the API management service. | `string` | n/a | yes |
| publisher\_email | The email of publisher/company. | `string` | n/a | yes |
| publisher\_name | The name of publisher/company. | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| allowed\_tenants | Tenants allowed to sign in to the developer portal (only with developer\_portal\_sign\_in). | `list(string)` | `[]` | no |
| api\_management\_logger\_settings | Api Management Logger Settings, specifies to what application insights to forward the Log data, if null the resource will not be created | <pre>object({<br/>    name                    = string,<br/>    application_insights_id = string,<br/>    connection_string       = string,<br/>    identity_client_id      = optional(string, "SystemAssigned")<br/>  })</pre> | `null` | no |
| developer\_portal\_client\_secret | Client secret for developer portal sign-in. API Management only accepts a secret here and keeps it in the state: create a short-lived one on the generated app registration and rotate it. | `string` | `null` | no |
| developer\_portal\_sign\_in | Entra ID sign-in for the developer portal. false (default) creates no app registration and no secret. Not needed for OAuth 2.0 API access. | `bool` | `false` | no |
| diagnostic\_settings | Settings for api management diagnostic, api-management-diagnostic will be created only if api\_management\_logger\_settings have been provided. | <pre>object({<br/>    sampling_percentage          = number,<br/>    always_log_errors            = bool,<br/>    log_client_ip                = bool,<br/>    verbosity                    = string, # possible values: verbose, information, error<br/>    http_correlation_protocol    = string, # possible values: None, Legacy, W3C<br/>    headers_to_log_request       = list(string),<br/>    headers_to_log_response      = list(string),<br/>    frontend_request_body_bytes  = optional(number, 32),<br/>    frontend_response_body_bytes = optional(number, 32),<br/>    backend_request_body_bytes   = optional(number, 32),<br/>    backend_response_body_bytes  = optional(number, 32)<br/>  })</pre> | <pre>{<br/>  "always_log_errors": true,<br/>  "backend_request_body_bytes": 32,<br/>  "backend_response_body_bytes": 32,<br/>  "frontend_request_body_bytes": 32,<br/>  "frontend_response_body_bytes": 32,<br/>  "headers_to_log_request": [<br/>    "content-type",<br/>    "accept",<br/>    "origin"<br/>  ],<br/>  "headers_to_log_response": [<br/>    "content-type",<br/>    "content-length",<br/>    "origin"<br/>  ],<br/>  "http_correlation_protocol": "W3C",<br/>  "log_client_ip": true,<br/>  "sampling_percentage": 5,<br/>  "verbosity": "information"<br/>}</pre> | no |
| diagnostics\_enabled | Send diagnostics to log\_analytics\_workspace\_id. Set to true when the workspace is created in the same apply (otherwise count cannot be known at plan time). Null means: enabled when log\_analytics\_workspace\_id is set. | `bool` | `null` | no |
| gateway\_logs\_sampling\_percentage | Share of requests written to ApiManagementGatewayLogs in log\_analytics\_workspace\_id (errors are always logged). | `number` | `100` | no |
| log\_analytics\_workspace\_id | The ID of a Log Analytics workspace (optional) for capturing additional diagnostics logs and metrics. | `string` | `null` | no |
| min\_api\_version | Lowest management API version accepted by the service. Older versions return secrets in plain reads. | `string` | `"2021-08-01"` | no |
| owners | List of AAD object IDs to set as API management owners. | `list(string)` | `[]` | no |
| public\_ip\_address\_id | ID of a standard SKU IPv4 Public IP. | `string` | `null` | no |
| public\_network\_access\_enabled | Public network access to the gateway. Must be true when the service is created; turn it off once a private endpoint is in place. | `bool` | `true` | no |
| redirect\_uris | List of additional redirect URIs for authenticating with the developer portal. | `list(string)` | `[]` | no |
| signin\_tenant | The signin tenant to use for registering AAD users in the developer portal | `string` | `null` | no |
| sku | Specifies the API managment pricing model. | `string` | `"Developer_1"` | no |
| subnet\_id | The ID of the subnet from which private IP addresses will be allocated for the Private Endpoint. | `string` | `null` | no |
| tags | Tags to apply to the API Management service. | `map(string)` | `{}` | no |
| virtual\_network\_type | Virtual network type: None, External or Internal. Null means no VNet integration. | `string` | `null` | no |
| xml\_content | The XML content for applying an APIM policy globally. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| application\_client\_id | Client ID of the developer portal sign-in app registration, or null when developer\_portal\_sign\_in is off. |
| developer\_portal\_url | n/a |
| gateway\_url | n/a |
| id | n/a |
| logger\_id | n/a |
| name | n/a |
| principal\_id | n/a |
| public\_ip\_addresses | n/a |
| security | Security posture, asserted by the tests. |
<!-- END_TF_DOCS -->
