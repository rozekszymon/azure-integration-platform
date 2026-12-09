# Role assignments (IAM)

Creates role assignments from a list. Each entry uses a built-in role name or a role definition ID, with optional ABAC condition.

## Usage

```hcl
module "iam" {
  source = "git::https://github.com/rozekszymon/azure-integration-platform.git//terraform/modules/basic/iam?ref=main"

  roles = [
    {
      object_id      = module.user_assigned_identity.principal_id
      principal_type = "ServicePrincipal"
      role_name      = "Azure Service Bus Data Receiver"
      scope          = module.service_bus.namespace_id
    },
  ]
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

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| role\_catalogue | ../role_catalogue | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_role_assignment.role_assignment](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| roles | List of role assignments. Set either role\_name (a role from the role catalogue) or role\_definition\_id (the GUID of a catalogue role, plain or as a full ID). | <pre>list(object({<br/>    name               = optional(string) // Free-form label, only for readability of your configuration.<br/>    object_id          = string<br/>    role_name          = optional(string)<br/>    role_definition_id = optional(string)<br/>    principal_type     = string // Group or ServicePrincipal (role catalogue), never User<br/>    scope              = string<br/>    description        = optional(string)<br/>    condition          = optional(string) // ABAC condition, version 2.0<br/>  }))</pre> | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| role\_assignment\_ids | Map of list index to role assignment ID. |
<!-- END_TF_DOCS -->
