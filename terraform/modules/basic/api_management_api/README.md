# API Management API

Imports an API (OpenAPI or WSDL) into API Management with product, diagnostics, an OAuth2 authorization server backed by a new Entra ID app registration and a policy that validates JWTs and authenticates to the backend (`public`, `basic-auth`, `body-auth`, `managed-identity`, `oauth` or `api-token`).

## Usage

```hcl
module "api_management_api" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/api_management_api?ref=main"

  resource_group_name       = "rg-integration-dev-weu"
  api_management_name       = module.api_management.name
  developer_portal_url      = module.api_management.developer_portal_url
  application_name          = "Orders API"
  authorization_tenant      = data.azurerm_client_config.current.tenant_id
  backend_type              = "managed-identity"
  managed_identity_resource = "api://orders-backend"

  api_settings = {
    name                  = "Orders"
    service_url           = "https://func-orders-dev-weu.azurewebsites.net/api"
    revision              = "1"
    basepath              = "orders"
    subscription_required = true
    openapi_file_path     = "${path.module}/openapi/orders.yaml"
  }

  aad_settings = {
    openid_url = "https://login.microsoftonline.com/<tenant-id>/v2.0/.well-known/openid-configuration"
    issuer     = "https://login.microsoftonline.com/<tenant-id>/v2.0"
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
| random | >= 3.6, < 4.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azuread | >= 3.0, < 4.0 |
| azurerm | >= 5.0, < 6.0 |
| random | >= 3.6, < 4.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azuread_application.application](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/application) | resource |
| [azuread_application_password.password](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/application_password) | resource |
| [azuread_group_member.registered_app_member](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/group_member) | resource |
| [azuread_service_principal.application](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/service_principal) | resource |
| [azurerm_api_management_api.api](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api) | resource |
| [azurerm_api_management_api_diagnostic.api_diagnostic](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_diagnostic) | resource |
| [azurerm_api_management_api_policy.api_policy](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_policy) | resource |
| [azurerm_api_management_authorization_server.oauth2](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_authorization_server) | resource |
| [azurerm_api_management_product.product](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_product) | resource |
| [azurerm_api_management_product_api.product_api](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_product_api) | resource |
| [random_uuid.app_role_uuid](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/uuid) | resource |
| [random_uuid.oath2_uuid](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/uuid) | resource |
| [azuread_client_config.current](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/data-sources/client_config) | data source |
| [azurerm_key_vault_secret.body_password](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/key_vault_secret) | data source |
| [azurerm_key_vault_secret.body_username](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/key_vault_secret) | data source |
| [azurerm_key_vault_secret.password](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/key_vault_secret) | data source |
| [azurerm_key_vault_secret.username](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/key_vault_secret) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| aad\_settings | An object representing the settings to be used for AAD authentication | <pre>object({<br/>    openid_url = string,<br/>    issuer     = string,<br/>  })</pre> | n/a | yes |
| api\_management\_name | The name of the API management service. | `string` | n/a | yes |
| api\_settings | Settings to use for this API. Either Openapi or wsdl file path should be set. | <pre>object({<br/>    name                  = string,<br/>    description           = optional(string),<br/>    service_url           = string,<br/>    revision              = string,<br/>    basepath              = string,<br/>    subscription_required = bool,<br/>    openapi_file_path     = optional(string),<br/>    wsdl_file_path        = optional(string)<br/>  })</pre> | n/a | yes |
| application\_name | The name to use for the application created to verify AAD authorization | `string` | n/a | yes |
| backend\_type | The type of backend used by the api. Should be public, basic-auth, body-auth or managed-identity | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| api\_diagnostic\_settings | Settings for api diagnostics, If not needed just provide a null value. Only created when api\_management\_logger\_id is set | <pre>object({<br/>    sampling_percentage       = number,<br/>    always_log_errors         = bool,<br/>    log_client_ip             = bool,<br/>    verbosity                 = string, # possible values: verbose, information, error<br/>    http_correlation_protocol = string, # possible values: None, Legacy, W3C,<br/>    headers_to_log_request    = list(string),<br/>    headers_to_log_response   = list(string)<br/>  })</pre> | <pre>{<br/>  "always_log_errors": true,<br/>  "headers_to_log_request": [<br/>    "content-type",<br/>    "accept",<br/>    "origin"<br/>  ],<br/>  "headers_to_log_response": [<br/>    "content-type",<br/>    "content-length",<br/>    "origin"<br/>  ],<br/>  "http_correlation_protocol": "W3C",<br/>  "log_client_ip": true,<br/>  "sampling_percentage": 5,<br/>  "verbosity": "verbose"<br/>}</pre> | no |
| api\_management\_logger\_id | The Id of the API management Logger | `string` | `null` | no |
| api\_token\_settings | Values for api-token authentication | <pre>object({<br/>    prefix = optional(string), // fe Bearer or ApiToken<br/>    token  = string            // Can be value or APIM named value: {{var_name}}<br/>  })</pre> | `null` | no |
| app\_api\_endpoint | The endpoint for the app's api. Defaults to the api's name when left empty | `string` | `null` | no |
| auth\_endpoint | Override for authorization endpoint in case custom oauth2 endpoints are used. | `string` | `null` | no |
| authorization\_tenant | the tenant to use for oauth requests. If not using custom auth/token endpoints this value should be set | `string` | `null` | no |
| basic\_auth\_settings | Settings to be used for basic auth, one can either use a key vault or provide the username and password directly using named values. | <pre>object({<br/>    key_vault_id    = optional(string),<br/>    username_secret = optional(string),<br/>    password_secret = optional(string),<br/>    username        = optional(string),<br/>    password        = optional(string),<br/>  })</pre> | `null` | no |
| body\_auth\_settings | Values used for body authentication | <pre>object({<br/>    key_vault_id    = string,<br/>    username_key    = string,<br/>    username_secret = string,<br/>    password_secret = string,<br/>    password_key    = string,<br/>  })</pre> | `null` | no |
| client\_registration\_endpoint | URI/URL for the location of client & app registration. | `string` | `"http://localhost"` | no |
| custom\_backend\_policy | Additional backend xml policies | `string` | `null` | no |
| custom\_outbound\_policy | Additional outbound xml policies | `string` | `null` | no |
| custom\_xml\_policy\_append | Additional xml policies to add to the policy | `string` | `null` | no |
| custom\_xml\_policy\_prepend | Additional xml policies to add to the policy before the default authentification policies are applied | `string` | `null` | no |
| developer\_portal\_url | url to the apim developer portal where this api is located | `string` | `null` | no |
| group\_id | Group ID where service principal of the existing application will belong to | `string` | `null` | no |
| managed\_identity\_resource | The resource to validate the managed identity | `string` | `null` | no |
| oauth\_settings | Values used for oAuth authentication to the back-end | <pre>object({<br/>    tenant_id     = string, // May contain value or APIM variable: {{var_name}}<br/>    scope         = string, // May contain value or APIM variable: {{var_name}}<br/>    client_id     = string, // May contain value or APIM variable: {{var_name}}<br/>    client_secret = string, // May contain value or APIM variable: {{var_name}}<br/>  })</pre> | `null` | no |
| owners | List of AAD object IDs to set as API management owners. | `list(any)` | `[]` | no |
| soap\_body\_key | The key used to prepend a json object in the body: {key: {object}} to transform for SOAP api as REST | `string` | `null` | no |
| soap\_pass\_through | Pass SOAP requests through unchanged (api\_type = soap). false imports the WSDL as a SOAP-to-REST API (api\_type = http) | `bool` | `false` | no |
| token\_endpoint | Override for token endpoint in case custom oauth2 endpoints are used. | `string` | `null` | no |
| wsdl\_selector | A selector for the wsdl file when only part of the document should be used | <pre>object({<br/>    service_name  = string,<br/>    endpoint_name = string<br/>  })</pre> | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| api\_audience | n/a |
| api\_audiences | n/a |
| api\_management\_api\_diagnostic | n/a |
| api\_name | n/a |
| application\_id | n/a |
| default\_role | n/a |
<!-- END_TF_DOCS -->
