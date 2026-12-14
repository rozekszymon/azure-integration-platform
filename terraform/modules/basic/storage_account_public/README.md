# Storage Account

Creates a storage account with blob CORS, soft delete, versioning, lifecycle (auto delete) rules, optional firewall, static website and diagnostics per sub-service. Despite the historical name, public blob access is off by default.

## Usage

```hcl
module "storage_account_public" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/storage_account_public?ref=main"

  name                = "stintegrationdevweu01"
  location            = "westeurope"
  resource_group_name = "rg-integration-dev-weu"
  replication_type    = "ZRS"

  delete_retention_policy_days = 7
  auto_delete_rules = [{
    name                = "cleanup-temp"
    prefixes            = ["temp/"]
    days_after_creation = 7
  }]
}
```

> Pin `ref` to a tag or commit for real deployments. Inside this repository you can also use a relative path.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9 |
| azurerm | >= 5.0, < 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azurerm | >= 5.0, < 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_monitor_diagnostic_setting.service](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_storage_account.storage_account](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account) | resource |
| [azurerm_storage_account_static_website.static_website](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account_static_website) | resource |
| [azurerm_storage_management_policy.storage_management_policy](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_management_policy) | resource |
| [azurerm_monitor_diagnostic_categories.service](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/monitor_diagnostic_categories) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| location | A datacenter location in Azure. | `string` | n/a | yes |
| name | Name of the storage account | `string` | n/a | yes |
| resource\_group\_name | Name of the resource group. | `string` | n/a | yes |
| allow\_public\_access | Allow or disallow public access to all blobs or containers in the storage account. | `bool` | `false` | no |
| authentication\_directory\_type | Active Directory Authentification Service Used. Possible Values AADDS and AD | `string` | `null` | no |
| auto\_delete\_rules | Describes the rules for auto deleting files after actions like creation, access of modification of a blob | <pre>set(object({<br/>    name                    = string,<br/>    prefixes                = list(string), // Blob prefixes for fillering<br/>    days_after_creation     = optional(number),<br/>    days_after_access       = optional(number),<br/>    days_after_modification = optional(number)<br/>  }))</pre> | `null` | no |
| blob\_versioning\_enabled | Enable blob versioning. | `bool` | `false` | no |
| container\_delete\_retention\_policy\_days | Number of days to retain deleted containers. Null disables it. | `number` | `null` | no |
| cors\_rules | Describes the CORS rules for the storage account | <pre>set(object({<br/>    allowed_headers    = list(string),<br/>    allowed_methods    = list(string),<br/>    allowed_origins    = list(string),<br/>    exposed_headers    = list(string),<br/>    max_age_in_seconds = number<br/>  }))</pre> | `[]` | no |
| custom\_domain | Describes the custom domain configuration for the storage account | <pre>object({<br/>    name          = string,<br/>    use_subdomain = optional(bool)<br/>  })</pre> | `null` | no |
| default\_to\_oauth\_authentication | Default to Entra ID authorization in the Azure portal. | `bool` | `true` | no |
| delete\_retention\_policy\_days | Number of days to retain deleted blobs. | `number` | `null` | no |
| enable\_https\_traffic\_only | Forces HTTPS when true | `bool` | `true` | no |
| is\_hns\_enabled | Is Hierarchical Namespace enabled? | `bool` | `false` | no |
| kind | Defines the kind to use for this storage account. | `string` | `"StorageV2"` | no |
| loganalytics\_diagnostic\_setting | Specifies the log categories that have to be sent to Log analytics. | <pre>object({<br/>    workspace_id = string, // log analytics workspace ID<br/>    blob = optional(object({<br/>      categories       = optional(list(string)), // null list,means send all categories<br/>      metrics          = optional(list(string)), // null list means send all metrics<br/>      destination_type = optional(string),       // AzureDiagnostics or Dedicated<br/>    })),<br/>    queue = optional(object({<br/>      categories       = optional(list(string)), // null list,means send all categories<br/>      metrics          = optional(list(string)), // null list means send all metrics<br/>      destination_type = optional(string),       // AzureDiagnostics or Dedicated<br/>    })),<br/>    table = optional(object({<br/>      categories       = optional(list(string)), // null list,means send all categories<br/>      metrics          = optional(list(string)), // null list means send all metrics<br/>      destination_type = optional(string),       // AzureDiagnostics or Dedicated<br/>    }))<br/>    file = optional(object({<br/>      categories       = optional(list(string)), // null list,means send all categories<br/>      metrics          = optional(list(string)), // null list means send all metrics<br/>      destination_type = optional(string),       // AzureDiagnostics or Dedicated<br/>    }))<br/>  })</pre> | `null` | no |
| min\_tls\_version | The minimum supported TLS version for the storage account. Only TLS1\_2 is accepted by azurerm 5.x. | `string` | `"TLS1_2"` | no |
| network\_rules | Storage firewall rules. Required when nfsv3\_enabled is true (this replaces the old automatic lookup of the caller IP). | <pre>object({<br/>    default_action             = optional(string, "Deny")<br/>    bypass                     = optional(list(string), ["AzureServices"])<br/>    ip_rules                   = optional(list(string), [])<br/>    virtual_network_subnet_ids = optional(list(string), [])<br/>  })</pre> | `null` | no |
| nfsv3\_enabled | Is NFSv3 protocol enabled? | `bool` | `false` | no |
| public\_network\_access | Public network access: Enabled, Disabled or SecuredByPerimeter. | `string` | `"Enabled"` | no |
| replication\_type | Defines the type of replication to use for this storage account (LRS, ZRS, GRS, RAGRS, GZRS, RAGZRS). | `string` | `"GRS"` | no |
| shared\_access\_key\_enabled | Allow Shared Key (account key / SAS) authorization. Off by default: callers use Entra ID and a data role. Only the Azure Files content share of Consumption (Y1) and Elastic Premium plans still needs it. | `bool` | `false` | no |
| static\_website | Describes the static website configuration for the storage account | <pre>object({<br/>    index_document = string,<br/>    error_document = string<br/>  })</pre> | `null` | no |
| tags | Tags to apply to the storage account. | `map(string)` | `{}` | no |
| tier | Defines the tier to use for this storage account. | `string` | `"Standard"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| id | n/a |
| name | n/a |
| primary\_access\_key | Only for the Azure Files content share of Consumption (Y1) and Elastic Premium Function Apps, which cannot use an identity there. Null while shared\_access\_key\_enabled is false. Never hand it to application code. |
| primary\_blob\_endpoint | n/a |
| primary\_table\_endpoint | n/a |
| primary\_web\_endpoint | n/a |
<!-- END_TF_DOCS -->
