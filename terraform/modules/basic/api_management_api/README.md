# API Management API

Imports an API (OpenAPI or WSDL) into API Management and protects it with **OAuth 2.0 and app roles**, without
secrets:

- an Entra ID app registration per API with app roles named `<Resource>.<Permission>` (`Orders.Read`,
  `Orders.Write`), access tokens v2;
- the service principal has *assignment required*: a caller without a role cannot even get a token;
- `callers` get only the roles they need (managed identities, service principals, groups; no single users);
- the API policy runs `validate-azure-ad-token` (tenant, audience, optional client allow-list, any API role) and
  keeps the token in `context.Variables["jwt"]`; each operation then requires its exact role with
  [`api_management_api_operation`](../api_management_api_operation) (`required_roles`, 403 otherwise);
- API Management calls the backend with its managed identity by default. Third-party backends (`basic-auth`,
  `body-auth`, `oauth`, `api-token`) read their secrets from Key Vault-backed named values (`{{name}}`, see
  [`api_management_named_values`](../api_management_named_values)), never from the state;
- no subscription keys by default (`subscription_required = false`), the `Authorization` header is never logged.

![API Management with OAuth 2.0 app roles](../../../../docs/diagrams/apim-oauth-app-roles.png)

## Usage

```hcl
module "orders_api" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/api_management_api?ref=main"

  resource_group_name       = "rg-shared-dev-weu"
  api_management_name       = module.api_management.name
  tenant_id                 = data.azurerm_client_config.current.tenant_id
  application_name          = "Orders API (dev)"
  managed_identity_resource = "api://orders-backend"

  api_settings = {
    name              = "Orders"
    service_url       = "https://func-orders-dev-weu.azurewebsites.net/api"
    revision          = "1"
    basepath          = "orders"
    openapi_file_path = "${path.module}/openapi/orders.yaml"
  }

  app_roles = {
    "Orders.Read"  = { display_name = "Read orders", description = "Read orders and their status" }
    "Orders.Write" = { display_name = "Write orders", description = "Create and cancel orders" }
  }

  callers = {
    publisher = { principal_object_id = module.publisher.principal_id, roles = ["Orders.Write"] }
    reporting = { principal_object_id = var.reporting_group_id, roles = ["Orders.Read"] }
  }
}

module "create_order" {
  source = "../api_management_api_operation"

  api_name               = module.orders_api.api_name
  api_management_name    = module.api_management.name
  resource_group_name    = "rg-shared-dev-weu"
  operation_id           = "create-order"
  operation_display_name = "Create order"
  description            = "Create an order"
  http_method            = "POST"
  url_template           = "/orders"
  required_roles         = ["Orders.Write"]
}
```

A caller gets a token for `api://orders/.default` with its own identity (no secret: managed identity or workload
identity federation) and sends it as `Authorization: Bearer <token>`. The token's `roles` claim holds only the roles
assigned to it.

Microsoft docs: [Protect an API with OAuth 2.0 and Entra ID](https://learn.microsoft.com/azure/api-management/api-management-howto-protect-backend-with-aad),
[validate-azure-ad-token](https://learn.microsoft.com/azure/api-management/validate-azure-ad-token-policy),
[App roles](https://learn.microsoft.com/entra/identity-platform/howto-add-app-roles-in-apps),
[Restrict an app to a set of users / assignment required](https://learn.microsoft.com/entra/identity-platform/howto-restrict-your-app-to-a-set-of-users),
[authentication-managed-identity](https://learn.microsoft.com/azure/api-management/authentication-managed-identity-policy),
[Key Vault named values](https://learn.microsoft.com/azure/api-management/api-management-howto-properties).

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
| [azuread_app_role_assignment.caller](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/app_role_assignment) | resource |
| [azuread_application.application](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/application) | resource |
| [azuread_service_principal.application](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/service_principal) | resource |
| [azurerm_api_management_api.api](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api) | resource |
| [azurerm_api_management_api_diagnostic.api_diagnostic](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_diagnostic) | resource |
| [azurerm_api_management_api_policy.api_policy](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_api_policy) | resource |
| [azurerm_api_management_product.product](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_product) | resource |
| [azurerm_api_management_product_api.product_api](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/api_management_product_api) | resource |
| [random_uuid.app_role](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/uuid) | resource |
| [azuread_client_config.current](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/data-sources/client_config) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| api\_management\_name | The name of the API management service. | `string` | n/a | yes |
| api\_settings | Settings to use for this API. Either openapi\_file\_path or wsdl\_file\_path must be set. subscription\_required defaults to false: callers authenticate with OAuth 2.0, not with a subscription key. | <pre>object({<br/>    name                  = string,<br/>    description           = optional(string),<br/>    service_url           = string,<br/>    revision              = string,<br/>    basepath              = string,<br/>    subscription_required = optional(bool, false),<br/>    openapi_file_path     = optional(string),<br/>    wsdl_file_path        = optional(string)<br/>  })</pre> | n/a | yes |
| app\_roles | App roles of the API by value, e.g. { "Orders.Read" = {...}, "Orders.Write" = {...} }. Callers get only the roles they need; operations require their exact role. allowed\_member\_types: Application (daemons, managed identities) and/or User. | <pre>map(object({<br/>    display_name         = string<br/>    description          = string<br/>    allowed_member_types = optional(list(string), ["Application"])<br/>  }))</pre> | n/a | yes |
| application\_name | Display name of the API's app registration, e.g. "Orders API (dev)". | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| tenant\_id | Microsoft Entra tenant ID whose tokens the API accepts. | `string` | n/a | yes |
| allowed\_client\_application\_ids | Optional allow-list of client application IDs (azp/appid claim). Empty accepts any client that holds a role. | `list(string)` | `[]` | no |
| api\_diagnostic\_settings | Settings for api diagnostics, If not needed just provide a null value. Only created when api\_management\_logger\_id is set. Authorization is never allowed in the logged headers. | <pre>object({<br/>    sampling_percentage       = number,<br/>    always_log_errors         = bool,<br/>    log_client_ip             = bool,<br/>    verbosity                 = string, # possible values: verbose, information, error<br/>    http_correlation_protocol = string, # possible values: None, Legacy, W3C,<br/>    headers_to_log_request    = list(string),<br/>    headers_to_log_response   = list(string)<br/>  })</pre> | <pre>{<br/>  "always_log_errors": true,<br/>  "headers_to_log_request": [<br/>    "content-type",<br/>    "accept",<br/>    "origin"<br/>  ],<br/>  "headers_to_log_response": [<br/>    "content-type",<br/>    "content-length",<br/>    "origin"<br/>  ],<br/>  "http_correlation_protocol": "W3C",<br/>  "log_client_ip": true,<br/>  "sampling_percentage": 5,<br/>  "verbosity": "information"<br/>}</pre> | no |
| api\_management\_logger\_id | The Id of the API management Logger | `string` | `null` | no |
| api\_token\_settings | Static token for a third-party backend, read from a Key Vault-backed named value. | <pre>object({<br/>    prefix            = optional(string), // e.g. Bearer or ApiToken<br/>    token_named_value = string            // Key Vault-backed named value<br/>  })</pre> | `null` | no |
| app\_api\_endpoint | Name in the application ID URI api://<name>. Defaults to the API name. | `string` | `null` | no |
| backend\_type | How API Management authenticates to the backend: managed-identity (default, no secret), public, or for third-party backends basic-auth, body-auth, oauth, api-token, which read their secrets from Key Vault-backed named values. | `string` | `"managed-identity"` | no |
| basic\_auth\_settings | Named values (Key Vault-backed, see api\_management\_named\_values) holding the backend's basic auth user name and password. | <pre>object({<br/>    username_named_value = string,<br/>    password_named_value = string,<br/>  })</pre> | `null` | no |
| body\_auth\_settings | Body keys and Key Vault-backed named values for body authentication. | <pre>object({<br/>    username_key         = string,<br/>    password_key         = string,<br/>    username_named_value = string,<br/>    password_named_value = string,<br/>  })</pre> | `null` | no |
| callers | Who may call the API and with which roles, e.g. { publisher = { principal\_object\_id = <managed identity>, roles = ["Orders.Write"] } }. Principals are service principals, managed identities or groups (no single users). | <pre>map(object({<br/>    principal_object_id = string<br/>    roles               = list(string)<br/>  }))</pre> | `{}` | no |
| custom\_backend\_policy | Additional backend xml policies | `string` | `null` | no |
| custom\_outbound\_policy | Additional outbound xml policies | `string` | `null` | no |
| custom\_xml\_policy\_append | Additional xml policies to add to the policy | `string` | `null` | no |
| custom\_xml\_policy\_prepend | Additional xml policies to add before token validation (e.g. rate-limit-by-key, CORS) | `string` | `null` | no |
| identifier\_uri | Full application ID URI, overrides api://<app\_api\_endpoint> (e.g. api://<tenant-id>/orders or a verified domain). | `string` | `null` | no |
| managed\_identity\_resource | Application ID URI of the backend for backend\_type managed-identity, e.g. api://orders-backend. The backend validates the token and its role. | `string` | `null` | no |
| oauth\_settings | Client credentials for a third-party OAuth backend. The secret comes from a Key Vault-backed named value. For Entra-protected backends use managed-identity instead. | <pre>object({<br/>    tenant_id                 = string, // value or {{named_value}}<br/>    scope                     = string, // value or {{named_value}}<br/>    client_id                 = string, // value or {{named_value}}<br/>    client_secret_named_value = string, // Key Vault-backed named value<br/>  })</pre> | `null` | no |
| owners | Object IDs of extra owners of the app registration. | `list(string)` | `[]` | no |
| soap\_body\_key | The key used to prepend a json object in the body: {key: {object}} to transform for SOAP api as REST | `string` | `null` | no |
| soap\_pass\_through | Pass SOAP requests through unchanged (api\_type = soap). false imports the WSDL as a SOAP-to-REST API (api\_type = http) | `bool` | `false` | no |
| wsdl\_selector | A selector for the wsdl file when only part of the document should be used | <pre>object({<br/>    service_name  = string,<br/>    endpoint_name = string<br/>  })</pre> | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| api\_audience | Application ID URI; callers request a token for "<api\_audience>/.default". |
| api\_management\_api\_diagnostic | n/a |
| api\_name | n/a |
| app\_role\_ids | App role IDs by value, e.g. { "Orders.Read" = "<uuid>" }. |
| application\_id | Client ID of the API's app registration (also accepted as token audience). |
| caller\_role\_assignments | Role assignments created for var.callers, by "<caller>/<role>". |
| product\_id | n/a |
| security | Security posture, asserted by the tests. |
| service\_principal\_object\_id | Object ID of the API's service principal (resource\_object\_id for extra app role assignments). |
<!-- END_TF_DOCS -->
