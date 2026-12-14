# Workload base (composite)

Workload layer: one resource group and one App Service plan shared by all apps of a workload. Production-like environments (`acc`, `prd` by default) automatically get the production SKU and optionally zone balancing and autoscaling; the rest get a cheaper SKU.

## Usage

```hcl
module "workload_base" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/composite/workload_base?ref=main"

  location            = "westeurope"
  environment         = "dev"
  resource_group_name = module.naming.workload.resource_group
  service_plan_name   = module.naming.workload.app_service_plan
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| resource\_group | ../../basic/resource_group | n/a |
| service\_plan | ../../basic/service_plan | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| environment | Environment id, compared with production\_environments. | `string` | n/a | yes |
| location | Azure region. | `string` | n/a | yes |
| resource\_group\_name | Name of the workload resource group (see the naming module: workload.resource\_group). | `string` | n/a | yes |
| service\_plan\_name | Name of the App Service plan (see the naming module: workload.app\_service\_plan). | `string` | n/a | yes |
| autoscale\_maximum | Maximum instances when autoscaling. | `number` | `3` | no |
| autoscale\_minimum | Minimum instances when autoscaling. | `number` | `1` | no |
| create\_resource\_group | Create the resource group. Set to false when the resource group vending pipeline (terraform/platform/resource\_groups) creates it and this deployment only gets Contributor on it. | `bool` | `true` | no |
| lock\_production | Put a CanNotDelete lock on the resource group in production-like environments. Needs Microsoft.Authorization/locks/* (Owner or User Access Administrator): the pipeline identity of this repository (Contributor + conditioned RBAC Administrator) does not have it, so leave this false and let the subscription owner lock the group with scripts/setup/lock-resource-groups.sh (.ps1). A CanNotDelete lock also blocks deleting role assignments and resources in the group, so Terraform replacements fail while it is set. | `bool` | `false` | no |
| non\_production\_sku | Plan SKU for the other environments. | `string` | `"B1"` | no |
| os\_type | Linux or Windows. | `string` | `"Linux"` | no |
| production\_autoscaling | Enable CPU-based autoscaling in production-like environments. | `bool` | `false` | no |
| production\_environments | Environments that get the production SKU and protections. | `list(string)` | <pre>[<br/>  "acc",<br/>  "prd"<br/>]</pre> | no |
| production\_sku | Plan SKU for production-like environments. | `string` | `"P1v3"` | no |
| production\_zone\_balancing | Spread production instances over availability zones (Premium v2-v4 SKU in a region with zones). Turning it on for an existing plan makes azurerm replace the plan, so decide before the first deployment. | `bool` | `false` | no |
| production\_zone\_worker\_count | Instances of a zone-balanced plan: at least 2, best a multiple of the region's zones (3 in most regions). | `number` | `3` | no |
| tags | Tags for all resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| delete\_lock\_enabled | Whether Terraform puts a CanNotDelete lock on the resource group (false by default: the owner locks it, see lock\_production). |
| resource\_group\_id | ID of the resource group, or null when it was created outside this module (create\_resource\_group = false). |
| resource\_group\_name | n/a |
| service\_plan\_id | Pass this to function\_app\_stack as existing\_service\_plan\_id. |
| sku\_name | n/a |
| zone\_balancing\_enabled | Whether the plan spreads its instances over availability zones. |
<!-- END_TF_DOCS -->
