# Naming

Pure naming module (no resources) for a three-layer integration platform: **shared** (Service Bus, API Management, monitoring), **workload** (resource group + App Service plan shared by the workload's apps) and **application** (resource group, Function App, storage, Key Vault, Application Insights, identity per app). Every stack derives the same names from the same inputs. Key Vault and storage names are compacted and capped at 24 characters.

With the usage below: `workload.app_service_plan` = `asp-orders-dev-weu`, `application.function_app` = `func-orders-publisher-dev-weu`, `application.key_vault` = `kvorderspublisherdevweu`, `shared.service_bus_namespace` = `sbns-shared-dev-weu`.

## Usage

```hcl
module "naming" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/naming?ref=main"

  workload       = "orders"
  application    = "publisher"
  environment    = "dev"
  location_short = "weu"
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| environment | Environment id, e.g. dev, tst, acc, prd. | `string` | n/a | yes |
| workload | Workload (product) name, e.g. "crm" or "erp". | `string` | n/a | yes |
| application | Application within the workload, e.g. "publisher", "subscriber" or "systemapi". Null returns no application names. | `string` | `null` | no |
| location\_short | Optional short region code, e.g. weu. | `string` | `""` | no |
| shared\_name | Name of the shared platform layer used in shared resource names. | `string` | `"shared"` | no |
| suffix | Optional suffix for globally unique names, e.g. "01". | `string` | `""` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| application | Names of the application resources, or null when application is not set. |
| service\_bus\_fully\_qualified\_namespace | <namespace>.servicebus.windows.net of the shared Service Bus. |
| shared | Names of the shared platform resources. |
| workload | Names of the workload resources (resource group, App Service plan). |
<!-- END_TF_DOCS -->
