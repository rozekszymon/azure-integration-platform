// An API in API Management protected with OAuth 2.0 (Microsoft Entra ID), with no secrets:
//
//   - its own app registration with app roles (e.g. Orders.Read, Orders.Write), access tokens v2
//   - the service principal requires an app role assignment: a caller without a role gets no token at all
//   - callers (managed identities, service principals, groups) get only the roles they need
//   - the API policy validates the token (validate-azure-ad-token: tenant, audience, optional client apps, roles)
//     and keeps it in context.Variables["jwt"]; operations require their exact role (api_management_api_operation)
//   - API Management calls the backend with its managed identity by default; other backends read their secrets
//     from Key Vault-backed named values ({{name}}), never from the state

locals {
  api_name         = lower(replace(var.api_settings.name, " ", "-"))
  app_api_endpoint = var.app_api_endpoint != null ? var.app_api_endpoint : local.api_name
  audience         = var.identifier_uri != null ? var.identifier_uri : "api://${local.app_api_endpoint}"

  role_values = sort(keys(var.app_roles))

  caller_roles = merge([
    for caller, c in var.callers : {
      for role in c.roles : "${caller}/${role}" => { principal_object_id = c.principal_object_id, role = role }
    }
  ]...)

  client_application_ids = length(var.allowed_client_application_ids) == 0 ? "" : <<-XML
    <client-application-ids>
      %{for id in var.allowed_client_application_ids}<application-id>${id}</application-id>
      %{endfor}</client-application-ids>
  XML

  roles_claim = <<-XML
    <required-claims>
      <claim name="roles" match="any">
        %{for role in local.role_values}<value>${role}</value>
        %{endfor}</claim>
    </required-claims>
  XML
}

#######################################################
##########     Entra ID: API with app roles  ##########
#######################################################

data "azuread_client_config" "current" {}

resource "random_uuid" "app_role" {
  for_each = var.app_roles
}

resource "azuread_application" "application" {
  display_name     = var.application_name
  owners           = concat([data.azuread_client_config.current.object_id], var.owners)
  sign_in_audience = "AzureADMyOrg"
  identifier_uris  = [local.audience]

  api {
    requested_access_token_version = 2
  }

  dynamic "app_role" {
    for_each = var.app_roles

    content {
      allowed_member_types = app_role.value.allowed_member_types
      description          = app_role.value.description
      display_name         = app_role.value.display_name
      enabled              = true
      id                   = random_uuid.app_role[app_role.key].result
      value                = app_role.key
    }
  }
}

resource "azuread_service_principal" "application" {
  client_id = azuread_application.application.client_id
  owners    = [data.azuread_client_config.current.object_id]

  // Only principals with an app role assignment can get a token for this API.
  app_role_assignment_required = true
}

resource "azuread_app_role_assignment" "caller" {
  for_each = local.caller_roles

  app_role_id         = azuread_application.application.app_role_ids[each.value.role]
  principal_object_id = each.value.principal_object_id
  resource_object_id  = azuread_service_principal.application.object_id
}

#######################################################
##########                API                ##########
#######################################################

resource "azurerm_api_management_api" "api" {
  name                  = local.api_name
  description           = var.api_settings.description
  resource_group_name   = var.resource_group_name
  api_management_name   = var.api_management_name
  service_url           = var.api_settings.service_url
  revision              = var.api_settings.revision
  display_name          = var.api_settings.name
  path                  = var.api_settings.basepath
  protocols             = ["https"]
  subscription_required = var.api_settings.subscription_required

  // soap_pass_through was removed from the provider; api_type "soap" is the pass-through equivalent.
  api_type = var.soap_pass_through ? "soap" : "http"

  import {
    content_format = var.api_settings.openapi_file_path != null ? "openapi" : "wsdl"
    content_value  = var.api_settings.openapi_file_path != null ? file(var.api_settings.openapi_file_path) : file(var.api_settings.wsdl_file_path)

    dynamic "wsdl_selector" {
      for_each = var.wsdl_selector != null ? [1] : []
      content {
        service_name  = var.wsdl_selector.service_name
        endpoint_name = var.wsdl_selector.endpoint_name
      }
    }
  }
}

######################################################
###########         API Diagnostics        ###########
######################################################

resource "azurerm_api_management_api_diagnostic" "api_diagnostic" {
  count = var.api_management_logger_id != null && var.api_diagnostic_settings != null ? 1 : 0

  identifier               = "applicationinsights"
  resource_group_name      = var.resource_group_name
  api_management_name      = var.api_management_name
  api_name                 = azurerm_api_management_api.api.name
  api_management_logger_id = var.api_management_logger_id

  sampling_percentage       = var.api_diagnostic_settings.sampling_percentage
  always_log_errors         = var.api_diagnostic_settings.always_log_errors
  log_client_ip             = var.api_diagnostic_settings.log_client_ip
  verbosity                 = var.api_diagnostic_settings.verbosity
  http_correlation_protocol = var.api_diagnostic_settings.http_correlation_protocol

  // The Authorization header is never logged.
  frontend_request {
    body_bytes     = 32
    headers_to_log = var.api_diagnostic_settings.headers_to_log_request
  }

  frontend_response {
    body_bytes     = 32
    headers_to_log = var.api_diagnostic_settings.headers_to_log_response
  }

  backend_request {
    body_bytes     = 32
    headers_to_log = var.api_diagnostic_settings.headers_to_log_request
  }

  backend_response {
    body_bytes     = 32
    headers_to_log = var.api_diagnostic_settings.headers_to_log_response
  }
}

#######################################################
##########            API Policy             ##########
#######################################################

resource "azurerm_api_management_api_policy" "api_policy" {
  api_name            = azurerm_api_management_api.api.name
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name

  xml_content = <<XML
<policies>
  <inbound>
    <base />
    %{if var.custom_xml_policy_prepend != null}
    ${var.custom_xml_policy_prepend}
    %{endif}
    <validate-azure-ad-token tenant-id="${var.tenant_id}" header-name="Authorization" failed-validation-httpcode="401" failed-validation-error-message="Unauthorized. Access token is missing or invalid." output-token-variable-name="jwt">
      ${local.client_application_ids}
      <audiences>
        <audience>${local.audience}</audience>
        <audience>${azuread_application.application.client_id}</audience>
      </audiences>
      ${local.roles_claim}
    </validate-azure-ad-token>
    <set-header name="Ocp-Apim-Subscription-Key" exists-action="delete" />
    %{if var.backend_type == "managed-identity"}
    <authentication-managed-identity resource="${var.managed_identity_resource}" output-token-variable-name="msi-access-token" ignore-error="false" />
    <set-header name="Authorization" exists-action="override">
      <value>@("Bearer " + (string)context.Variables["msi-access-token"])</value>
    </set-header>
    %{endif}
    %{if var.backend_type == "basic-auth"}
    <authentication-basic username="{{${var.basic_auth_settings.username_named_value}}}" password="{{${var.basic_auth_settings.password_named_value}}}" />
    %{endif}
    %{if var.backend_type == "body-auth"}
    <set-body>@{
        var body = context.Request.Body.As<JObject>();
        %{if var.soap_body_key != null}
        body["${var.soap_body_key}"]["${var.body_auth_settings.username_key}"] = "{{${var.body_auth_settings.username_named_value}}}";
        body["${var.soap_body_key}"]["${var.body_auth_settings.password_key}"] = "{{${var.body_auth_settings.password_named_value}}}";
        %{else}
        body["${var.body_auth_settings.username_key}"] = "{{${var.body_auth_settings.username_named_value}}}";
        body["${var.body_auth_settings.password_key}"] = "{{${var.body_auth_settings.password_named_value}}}";
        %{endif}
        return body.ToString();
        }
    </set-body>
    %{endif}
    %{if var.backend_type == "oauth"}
    <send-request ignore-error="false" timeout="20" response-variable-name="bearerToken" mode="new">
      <set-url>https://login.microsoftonline.com/${var.oauth_settings.tenant_id}/oauth2/v2.0/token</set-url>
      <set-method>POST</set-method>
      <set-header name="Content-Type" exists-action="override">
        <value>application/x-www-form-urlencoded</value>
      </set-header>
      <set-body>@{
        return "client_id=${var.oauth_settings.client_id}&scope=${var.oauth_settings.scope}&client_secret={{${var.oauth_settings.client_secret_named_value}}}&grant_type=client_credentials";
        }
      </set-body>
    </send-request>
    <set-header name="Authorization" exists-action="override">
      <value>@("Bearer " + (String)((IResponse)context.Variables["bearerToken"]).Body.As<JObject>()["access_token"])</value>
    </set-header>
    %{endif}
    %{if var.backend_type == "api-token"}
    <set-header name="Authorization" exists-action="override">
      <value>${var.api_token_settings.prefix != null ? "${var.api_token_settings.prefix} " : ""}{{${var.api_token_settings.token_named_value}}}</value>
    </set-header>
    %{endif}
    %{if var.custom_xml_policy_append != null}
    ${var.custom_xml_policy_append}
    %{endif}
  </inbound>

  <backend>
    %{if var.custom_backend_policy != null}
    ${var.custom_backend_policy}
    %{else}
    <base />
    %{endif}
  </backend>

  <outbound>
    <base />
    %{if var.custom_outbound_policy != null}
    ${var.custom_outbound_policy}
    %{endif}
  </outbound>
</policies>
XML

  lifecycle {
    precondition {
      condition     = var.backend_type != "managed-identity" || var.managed_identity_resource != null
      error_message = "Set managed_identity_resource (the backend's application ID URI) for backend_type managed-identity."
    }
  }
}

######################################################
#############        API products        #############
######################################################

resource "azurerm_api_management_product" "product" {
  product_id            = azurerm_api_management_api.api.name
  api_management_name   = var.api_management_name
  resource_group_name   = var.resource_group_name
  display_name          = azurerm_api_management_api.api.display_name
  subscription_required = var.api_settings.subscription_required
  approval_required     = var.api_settings.subscription_required ? true : null
  subscriptions_limit   = var.api_settings.subscription_required ? 10 : null
  published             = true
}

resource "azurerm_api_management_product_api" "product_api" {
  api_name            = azurerm_api_management_api.api.name
  product_id          = azurerm_api_management_product.product.product_id
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name
}
